// Partial playback (an editing aid): play a song from a ! marker or from the
// bar given with --start.
//
// The start song's tracks are rebuilt in the finished sequence image. Each new
// track holds the state in effect at the start tick, the rest of a note the
// start cuts, the rest of every loop and subroutine the start lies in, and then
// a copy of the remaining original track. Loops store no addresses, so copied
// data runs anywhere and the driver needs no new command.
#include "MMLReader.h"

#include <optional>
#include <tuple>

namespace
{
	struct StartFrame
	{
		int count = 0;
		size_t addr = 0;
	};

	struct StartSim
	{
		size_t pc = 0;
		std::vector<StartFrame> stack;
		std::optional<size_t> forever;	// the position after L, once L has run
		bool loopedL = false;			// L ran inside a loop or subroutine
		long long tick = 0;
		long long seq = 0;
		int defLen = 1;
		int device = 0;
	};

	enum class StartHalt { Running, Ended, Song };

	struct StartItem
	{
		long long seq = 0;
		std::vector<unsigned char> bytes;
	};

	constexpr long long maxStartSteps = 5000000;

	[[noreturn]] void startError(const std::string& message)
	{
		std::cerr << message << std::endl;
		exit(1);
	}

	bool isEvent(unsigned char cmd)
	{
		return cmd <= REST_DEFLEN || (cmd >= 0x80 && cmd <= REST_LENGTH);
	}

	// Length of an instruction as the driver reads it, including its arguments.
	size_t instructionLength(const std::vector<unsigned char>& data, size_t pc, int device)
	{
		const unsigned char cmd = data.at(pc);
		if (cmd < REST_DEFLEN || cmd == REST_DEFLEN)
		{
			return 1;
		}
		if (cmd >= 0x80 && cmd <= REST_LENGTH)
		{
			return 2;
		}
		switch (cmd)
		{
		case LOOP_START: case GATE_TIME: case KEYSHIFT_REL: case KEYSHIFT_ABS: case PLAY_DATA:
		case DEF_LENGTH: case VOLUME: case FREQ_ENV_SHIFT: case DETUNE: case HW_SWEEP:
		case FDS_MOD_TONE: case FDS_MOD_ENV:
			return 2;
		case TONE:
			return device == DEV_2A03_DPCM ? 5 : 2;
		case HW_ENV:
			// SS5B: e* is 2 bytes; e<rate>,<shape> is 5 (flag, rate low and high, shape).
			return device >= DEV_SS5B_SQR1 && device <= DEV_SS5B_SQR3 && data.at(pc + 1) != 0 ? 5 : 2;
		case SW_SWEEP: case SUBROUTINE: case FDS_MOD_FREQ:
			return 3;
		case TEMPO: case VOLUME_ENV: case FREQ_ENV: case NOTE_ENV: case TONE_ENV: case MEM_WRITE:
			return 4;
		case N163_WAVE_SETUP:
			return 5;
		case VRC7_PATCH:
			return 9;
		default:
			return 1;	// the rest are one byte, and the driver skips unknown commands as one byte
		}
	}

	int eventLength(const std::vector<unsigned char>& data, const StartSim& s)
	{
		const unsigned char cmd = data.at(s.pc);
		return cmd <= REST_DEFLEN ? s.defLen : data.at(s.pc + 1);
	}

	// Run one instruction through the driver's control flow, without sound.
	StartHalt step(const std::vector<unsigned char>& data, StartSim& s)
	{
		const unsigned char cmd = data.at(s.pc);
		++s.seq;
		if (isEvent(cmd))
		{
			s.tick += eventLength(data, s);
			s.pc += instructionLength(data, s.pc, s.device);
			return StartHalt::Running;
		}
		switch (cmd)
		{
		case LOOP_START:
			s.stack.push_back({ data.at(s.pc + 1), s.pc + 2 });
			s.pc += 2;
			break;
		case LOOP_END:
		{
			if (s.stack.empty())
			{
				startError("Internal error: ] without a loop while finding the start position.");
			}
			auto& top = s.stack.back();
			top.count = (top.count - 1) & 0xff;
			if (top.count == 0)
			{
				s.stack.pop_back();
				s.pc += 1;
			}
			else if (top.count == 1)
			{
				// The last pass: a later : leaves to the position after ].
				const size_t after = s.pc + 1;
				s.pc = top.addr;
				top.addr = after;
			}
			else
			{
				s.pc = top.addr;
			}
			break;
		}
		case LOOP_MID_END:
			if (s.stack.empty())
			{
				startError("Internal error: : without a loop while finding the start position.");
			}
			if (s.stack.back().count >= 2)
			{
				s.pc += 1;
			}
			else
			{
				s.pc = s.stack.back().addr;
				s.stack.pop_back();
			}
			break;
		case SUBROUTINE:
			s.stack.push_back({ 1, s.pc + 3 });
			s.pc = data.at(s.pc + 1) | (data.at(s.pc + 2) << 8);
			break;
		case INF_LOOP:
			s.loopedL |= !s.stack.empty();
			s.pc += 1;
			s.forever = s.pc;
			break;
		case TRACK_END:
			if (!s.forever)
			{
				return StartHalt::Ended;
			}
			s.pc = *s.forever;
			break;
		case PLAY_DATA:
			return StartHalt::Song;
		case DEF_LENGTH:
			s.defLen = data.at(s.pc + 1);
			s.pc += 2;
			break;
		default:
			s.pc += instructionLength(data, s.pc, s.device);
			break;
		}
		return StartHalt::Running;
	}

	int word(const std::vector<unsigned char>& data, size_t pos)
	{
		return data.at(pos) | (data.at(pos + 1) << 8);
	}

	void putWord(std::vector<unsigned char>& data, size_t pos, size_t value)
	{
		data.at(pos) = static_cast<unsigned char>(value);
		data.at(pos + 1) = static_cast<unsigned char>(value >> 8);
	}

	struct TrackEntry
	{
		int track = 0;
		int device = 0;
		size_t headerPos = 0;	// position of this track's entry in the song header
		size_t addr = 0;
	};

	// The song header: 4 bytes a track (number, device, address) up to $ff.
	std::vector<TrackEntry> readTracks(const std::vector<unsigned char>& data, size_t header)
	{
		std::vector<TrackEntry> tracks;
		for (size_t pos = header; data.at(pos) != 0xff; pos += 4)
		{
			tracks.push_back({ data.at(pos), data.at(pos + 1), pos, static_cast<size_t>(word(data, pos + 2)) });
		}
		return tracks;
	}

	size_t defaultLengthPos(const std::vector<unsigned char>& data, size_t header)
	{
		size_t pos = header;
		while (data.at(pos) != 0xff)
		{
			pos += 4;
		}
		return pos + 1;
	}
}

void MMLReader::applyStart()
{
	const int songCount = static_cast<int>(musiclist.size());
	auto songHeader = [&](int index) { return static_cast<size_t>(word(seqdata, index * 2)); };
	auto fresh = [&](size_t header, const TrackEntry& track)
	{
		StartSim s;
		s.pc = track.addr;
		s.device = track.device;
		s.defLen = seqdata.at(defaultLengthPos(seqdata, header));
		return s;
	};
	auto run = [&](StartSim& s, const std::function<bool(StartSim&, unsigned char)>& visit)
	{
		for (long long steps = 0;; ++steps)
		{
			if (steps > maxStartSteps)
			{
				startError("The start position is too far into the song to find.");
			}
			const unsigned char cmd = seqdata.at(s.pc);
			if (visit(s, cmd))
			{
				return StartHalt::Running;
			}
			const auto halt = step(seqdata, s);
			if (halt != StartHalt::Running)
			{
				return halt;
			}
		}
	};

	int song = -1;		// index into musiclist
	long long target = 0;
	if (startOption.bar > 0)
	{
		const int music = startOption.hasMusic ? startOption.music : *std::min_element(musiclist.begin(), musiclist.end());
		const auto found = std::find(musiclist.begin(), musiclist.end(), music);
		if (found == musiclist.end())
		{
			startError("--start names undefined Music" + std::to_string(music) + ".");
		}
		song = static_cast<int>(found - musiclist.begin());
		target = static_cast<long long>(startOption.bar - 1) * songTimebase.at(music);
	}
	else
	{
		if (!startMarked)
		{
			return;
		}
		// The lowest numbered song with a reached marker; in it, the earliest marker.
		std::vector<int> order(songCount);
		std::iota(order.begin(), order.end(), 0);
		std::sort(order.begin(), order.end(), [&](int a, int b) { return musiclist[a] < musiclist[b]; });
		for (const int index : order)
		{
			const size_t header = songHeader(index);
			std::optional<long long> earliest;
			for (const auto& track : readTracks(seqdata, header))
			{
				auto s = fresh(header, track);
				bool hit = false;
				// One pass: the end of the track also stops an L loop.
				run(s, [&hit](StartSim&, unsigned char cmd)
				{
					hit = cmd == START_MARK;
					return hit || cmd == TRACK_END;
				});
				if (hit && (!earliest || s.tick < *earliest))
				{
					earliest = s.tick;
				}
			}
			if (earliest)
			{
				song = index;
				target = *earliest;
				break;
			}
		}
		if (song < 0)
		{
			startError("The start marker ! is never reached.");
		}
	}

	const size_t header = songHeader(song);
	const auto tracks = readTracks(seqdata, header);
	if (tracks.empty())
	{
		startError("Internal error: Music" + std::to_string(musiclist[song]) + " has no track.");
	}
	size_t firstTrack = tracks.front().addr;
	for (const auto& track : tracks)
	{
		firstTrack = (std::min)(firstTrack, track.addr);
	}
	const size_t headerSize = firstTrack - header;
	const size_t blockEnd = song + 1 < songCount ? songHeader(song + 1) : seqdata.size();

	// Tempo is shared: the one the driver runs last before the start wins. In a
	// frame the driver runs the tracks from the last header entry to the first.
	struct Global { long long tick = -1; int order = 0; long long seq = 0; StartItem item; };
	std::optional<Global> tempo;
	std::vector<std::vector<unsigned char>> entries;
	bool anyPlays = false;

	for (size_t t = 0; t < tracks.size(); t++)
	{
		const auto& track = tracks[t];
		std::map<int, StartItem> slots;
		std::map<int, StartItem> writes;
		int volume = 15;
		int key = 0;
		bool volumeSeen = false;
		bool keySeen = false;
		long long volumeSeq = 0;
		long long keySeq = 0;
		int partialCmd = -1;
		int partialLength = 0;
		auto item = [&](const StartSim& s)
		{
			const auto length = instructionLength(seqdata, s.pc, s.device);
			return StartItem{ s.seq, { seqdata.begin() + s.pc, seqdata.begin() + s.pc + length } };
		};

		auto s = fresh(header, track);
		const auto halt = run(s, [&](StartSim& state, unsigned char cmd)
		{
			if (isEvent(cmd))
			{
				const int length = eventLength(seqdata, state);
				if (state.tick + length <= target)
				{
					return false;
				}
				if (state.tick < target)
				{
					partialCmd = cmd;
					partialLength = static_cast<int>(state.tick + length - target);
				}
				return true;
			}
			// The last byte of the data can be a TRACK_END, so read the argument only when there is one.
			auto argument = [&]() { return seqdata.at(state.pc + 1); };
			switch (cmd)
			{
			case GATE_TIME: case DEF_LENGTH: case FREQ_ENV_SHIFT: case DETUNE: case HW_SWEEP: case HW_ENV:
			case TONE: case FDS_MOD_FREQ: case FDS_MOD_TONE: case FDS_MOD_ENV: case N163_WAVE_SETUP: case VRC7_PATCH:
				slots[cmd] = item(state);
				break;
			case VOLUME_ENV: case VOLUME_ENV_STOP: case FREQ_ENV: case FREQ_ENV_STOP:
			case NOTE_ENV: case NOTE_ENV_STOP: case TONE_ENV: case TONE_ENV_STOP:
				slots[VOLUME_ENV + ((cmd - VOLUME_ENV) & ~1)] = item(state);
				break;
			case SW_SWEEP: case SW_SWEEP_STOP:
				slots[SW_SWEEP] = item(state);
				break;
			case MEM_WRITE:
				writes[word(seqdata, state.pc + 1)] = item(state);
				break;
			case KEYSHIFT_REL:
				key = (key + argument()) & 0xff;
				keySeen = true;
				keySeq = state.seq;
				break;
			case KEYSHIFT_ABS:
				key = argument();
				keySeen = true;
				keySeq = state.seq;
				break;
			case VOLUME:
			{
				// The driver: $00-$0f set, $10-$1f add, $20-$ff add signed; below 0 is 0.
				const int arg = argument();
				if (arg < 0x10)
				{
					volume = arg;
				}
				else
				{
					volume = (volume + (arg < 0x20 ? arg & 0x0f : arg)) & 0xff;
					if (volume & 0x80)
					{
						volume = 0;
					}
				}
				volumeSeen = true;
				volumeSeq = state.seq;
				break;
			}
			case TEMPO:
			{
				const int order = -static_cast<int>(t);
				if (!tempo || std::tuple(state.tick, order, state.seq) > std::tuple(tempo->tick, tempo->order, tempo->seq))
				{
					tempo = Global{ state.tick, order, state.seq, item(state) };
				}
				break;
			}
			default:
				break;	// control flow, slurs, @0-style key-off and markers do not carry over
			}
			return false;
		});

		std::vector<unsigned char> entry;
		if (halt == StartHalt::Song)
		{
			startError("The start position of Music" + std::to_string(musiclist[song]) + " comes after a Music change (@p) in Track"
				+ std::to_string(track.track) + ".");
		}
		if (halt == StartHalt::Ended)
		{
			entry.push_back(TRACK_END);	// ended before the start: silent
			entries.push_back(std::move(entry));
			continue;
		}
		if (s.loopedL)
		{
			startError("Track" + std::to_string(track.track) + " has L inside a loop or subroutine before the start position.");
		}
		anyPlays = true;

		// Restore the state in the order its commands last ran.
		std::vector<StartItem> state;
		for (auto& [slot, saved] : slots)
		{
			state.push_back(std::move(saved));
		}
		for (auto& [address, saved] : writes)
		{
			state.push_back(std::move(saved));
		}
		if (keySeen)
		{
			state.push_back({ keySeq, { KEYSHIFT_ABS, static_cast<unsigned char>(key) } });
		}
		if (volumeSeen)
		{
			// Only 0-15 can be set directly; above that add to 15.
			StartItem v{ volumeSeq, { VOLUME, static_cast<unsigned char>((std::min)(volume, 15)) } };
			for (int rest = volume - 15; rest > 0; rest -= 15)
			{
				v.bytes.push_back(VOLUME);
				v.bytes.push_back(static_cast<unsigned char>(0x10 | (std::min)(rest, 15)));
			}
			state.push_back(std::move(v));
		}
		std::stable_sort(state.begin(), state.end(), [](const StartItem& a, const StartItem& b) { return a.seq < b.seq; });
		for (const auto& saved : state)
		{
			entry.insert(entry.end(), saved.bytes.begin(), saved.bytes.end());
		}

		auto copy = [&](size_t pc)
		{
			const auto length = instructionLength(seqdata, pc, s.device);
			if (seqdata.at(pc) != START_MARK)
			{
				entry.insert(entry.end(), seqdata.begin() + pc, seqdata.begin() + pc + length);
			}
			return pc + length;
		};

		// A note or rest the start cuts plays again for its remaining length.
		if (partialCmd >= 0)
		{
			s.pc += instructionLength(seqdata, s.pc, s.device);
			const bool rest = partialCmd == REST_DEFLEN || partialCmd == REST_LENGTH;
			entry.push_back(rest ? REST_LENGTH : static_cast<unsigned char>(0x80 + (partialCmd < 0x80 ? partialCmd : partialCmd - 0x80)));
			entry.push_back(static_cast<unsigned char>(partialLength));
		}

		// The rest of the loops and subroutines around the start, unrolled. A
		// loop that starts inside them is copied whole.
		while (!s.stack.empty())
		{
			const unsigned char cmd = seqdata.at(s.pc);
			if (cmd == LOOP_START)
			{
				int depth = 0;
				size_t pc = s.pc;
				do
				{
					const unsigned char c = seqdata.at(pc);
					if (c == LOOP_START)
					{
						depth++;
					}
					else if (c == LOOP_END)
					{
						depth--;
					}
					else if (c == TRACK_END)
					{
						startError("Internal error: a loop has no ] after the start position.");
					}
					pc = copy(pc);
				} while (depth > 0);
				s.pc = pc;
			}
			else if (cmd == LOOP_END || cmd == LOOP_MID_END)
			{
				step(seqdata, s);
			}
			else if (cmd == INF_LOOP || cmd == TRACK_END)
			{
				startError("Internal error: the track ends inside a loop after the start position.");
			}
			else
			{
				s.pc = copy(s.pc);
			}
			if (entry.size() > 0xffff)
			{
				startError("Unrolling the loops around the start position makes the track too large.");
			}
		}

		// The rest of the track. Started after L, it goes on to play from L again.
		while (seqdata.at(s.pc) != TRACK_END)
		{
			s.pc = copy(s.pc);
		}
		if (s.forever)
		{
			for (size_t pc = *s.forever - 1; seqdata.at(pc) != TRACK_END;)
			{
				pc = copy(pc);
			}
		}
		entry.push_back(TRACK_END);
		entries.push_back(std::move(entry));
	}
	if (!anyPlays)
	{
		startError("The start position is after the end of Music" + std::to_string(musiclist[song]) + ".");
	}
	if (tempo)
	{
		auto& first = entries.front();
		first.insert(first.begin(), tempo->item.bytes.begin(), tempo->item.bytes.end());
	}

	// Rebuild the song's block: the same header, then the new tracks. The blocks
	// after it move, so their song table and header addresses move as well.
	std::vector<unsigned char> block(seqdata.begin() + header, seqdata.begin() + header + headerSize);
	size_t pos = header + headerSize;
	for (size_t t = 0; t < tracks.size(); t++)
	{
		putWord(block, tracks[t].headerPos - header + 2, pos);
		block.insert(block.end(), entries[t].begin(), entries[t].end());
		pos += entries[t].size();
	}
	const long long delta = static_cast<long long>(block.size()) - static_cast<long long>(blockEnd - header);
	for (int index = song + 1; index < songCount; index++)
	{
		const size_t later = songHeader(index);
		for (const auto& track : readTracks(seqdata, later))
		{
			putWord(seqdata, track.headerPos + 2, static_cast<size_t>(static_cast<long long>(track.addr) + delta));
		}
		putWord(seqdata, index * 2, static_cast<size_t>(static_cast<long long>(later) + delta));
	}
	seqdata.erase(seqdata.begin() + header, seqdata.begin() + blockEnd);
	seqdata.insert(seqdata.begin() + header, block.begin(), block.end());
	if (seqdata.size() > 0xffff)
	{
		startError("The music data is too large after adding the start position.");
	}

	startIndex = song;
	startMusic = musiclist[song];
	startTick = target;
}
