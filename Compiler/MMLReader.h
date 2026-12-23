#pragma once
#include <vector>
#include <iostream>
#include <fstream>
#include <sstream>
#include <string>
#include <string_view>
#include <algorithm>
#include <map>
#include <set>
#include <tuple>
#include <queue>
#include <filesystem>
#include <functional>
#include <numeric>

#include "TrackData.h"
#include "EnvData.h"
#include "SubData.h"
#include "DpcmInfo.h"
#include "Utils.h"
#include "NoteMapDif.h"
#include "cmpByStringLength.h"

#define REST_DEFLEN			0x6c
#define LOOP_START			0x6d
#define LOOP_END			0x6e			
#define LOOP_MID_END		0x6f
#define GATE_TIME			0x70
#define KEYSHIFT_REL		0x71
#define KEYSHIFT_ABS		0x72
#define TAI_SLUR			0x73
#define TONE				0x74
#define TEMPO				0x75
#define PLAY_DATA			0x76
#define VOLUME_ENV			0x77
#define VOLUME_ENV_STOP		0x78
#define FREQ_ENV			0x79
#define FREQ_ENV_STOP		0x7a
#define NOTE_ENV			0x7b
#define NOTE_ENV_STOP		0x7c
#define TONE_ENV			0x7d
#define TONE_ENV_STOP		0x7e
#define TRACK_END			0x7f
#define START_MARK			0xfc			// ! (途中から再生の開始位置)。ドライバは未知のコマンドとして1バイト読み飛ばす

#define REST_LENGTH			0xec
#define INF_LOOP			0xed
#define DEF_LENGTH			0xee
#define VOLUME				0xef
#define VOLUME_REL			VOLUME
#define VOLUME_ABS			VOLUME
#define FREQ_ENV_SHIFT		0xf0
#define DETUNE				0xf1
#define HW_SWEEP			0xf2
#define HW_ENV				0xf3
#define SW_SWEEP			0xf4
#define SW_SWEEP_STOP		0xf5
#define ENV_DISABLE			0xf6
#define MEM_WRITE			0xf7
#define SUBROUTINE			0xf8
#define FDS_MOD_FREQ		0xf9
#define FDS_MOD_TONE		0xfa
#define FDS_MOD_ENV			0xfb
#define N163_WAVE_SETUP		0xfd
#define VRC7_PATCH			0xfe

#define DEV_2A03_SQR1		0
#define DEV_2A03_SQR2		1
#define DEV_2A03_TRI		2
#define DEV_2A03_NOISE		3
#define DEV_2A03_DPCM		4
#define DEV_VRC6_SQR1		5
#define DEV_VRC6_SQR2		6
#define DEV_VRC6_SAW		7
#define DEV_MMC5_SQR1		8
#define DEV_MMC5_SQR2		9
#define DEV_SS5B_SQR1		10
#define DEV_SS5B_SQR2		11
#define DEV_SS5B_SQR3		12
#define DEV_FDS				13
#define DEV_N163_CH1		14
#define DEV_N163_CH2		15
#define DEV_N163_CH3		16
#define DEV_N163_CH4		17
#define DEV_N163_CH5		18
#define DEV_N163_CH6		19
#define DEV_N163_CH7		20
#define DEV_N163_CH8		21
#define DEV_VRC7_CH1		22
#define DEV_VRC7_CH2		23
#define DEV_VRC7_CH3		24
#define DEV_VRC7_CH4		25
#define DEV_VRC7_CH5		26
#define DEV_VRC7_CH6		27

// 途中から再生の開始位置。barが0ならMMLの!に従う
struct StartOption
{
	int bar = 0;
	bool hasMusic = false;
	int music = 0;
};

// tickの端数を表す有理数（分母は常に正で約分済み）
struct TickFraction
{
	long long num = 0;
	long long den = 1;

	TickFraction() = default;
	TickFraction(long long n, long long d = 1) : num(n), den(d) { normalize(); }

	void normalize()
	{
		if (den < 0)
		{
			num = -num;
			den = -den;
		}
		long long divisor = std::gcd(num, den);
		if (divisor > 1)
		{
			num /= divisor;
			den /= divisor;
		}
	}

	// 以下の最大の整数
	long long floor() const
	{
		return num >= 0 ? num / den : -((-num + den - 1) / den);
	}

	TickFraction& operator+=(const TickFraction& right)
	{
		long long common = std::lcm(den, right.den);
		num = num * (common / den) + right.num * (common / right.den);
		den = common;
		normalize();
		return *this;
	}

	TickFraction& operator-=(const TickFraction& right)
	{
		return *this += TickFraction(-right.num, right.den);
	}

	friend TickFraction operator+(TickFraction left, const TickFraction& right) { return left += right; }
	friend TickFraction operator-(TickFraction left, const TickFraction& right) { return left -= right; }
	friend TickFraction operator*(const TickFraction& left, long long right) { return TickFraction(left.num * right, left.den); }
};

// ループ・サブルーチン・Lの1周分を丸めるときに長さを書き換える音符
struct NoteRef
{
	static constexpr size_t none = static_cast<size_t>(-1);
	size_t pos = none;		// 最後の分割のコマンド位置（音長付きなら次のバイトが音長）
	int defaultTicks = 0;	// 音長なしで出力したときのデフォルト音長
};

// 繰り返し（ループとL）の中でのドライバのデフォルト音長の使われ方。
// 中で変えたlは次の周の先頭にも引き継がれる
struct DefaultUse
{
	int carried = -1;		// 次の周へ引き継ぐ値。先頭でのdriverTicksか、中で最後に指定されたl
	bool set = false;		// 先頭以降にDEF_LENGTHがあった
	bool byCall = false;	// 最後のDEF_LENGTHはサブルーチン呼び出しの前に補ったもの
	bool depends = false;	// 先頭のデフォルト音長のまま鳴る音符がある
};

// 音長の誤差補正に使う、トラックの進行状況
struct LengthTiming
{
	int driverTicks = -1; // Unknown on subroutine entry
	int inherited = 0;		// サブルーチンでlが指定されるまでの、呼び出し元のデフォルト音長。なければ0
	bool usesCallerDefault = false;
	std::vector<DefaultUse> loops;
	DefaultUse forever;
	TickFraction fraction;	// 理想の長さから実際に鳴らしたtick数を引いた値。次の音符へ繰り越す
	long long ticks = 0;	// 鳴らしたtick数（ループとサブルーチン呼び出しは全周分）
	NoteRef lastNote;		// 直近のループ／呼び出し境界以降で最後の音符

	// byLength: lによる変更。サブルーチン呼び出しの前に補ったものは次の周へ引き継がない
	void setDriver(int value, bool byLength = true)
	{
		driverTicks = value;
		auto update = [&](DefaultUse& use)
		{
			use.set = true;
			use.byCall = !byLength;
			if (byLength)
			{
				use.carried = value;
			}
		};
		update(forever);
		for (auto& loop : loops)
		{
			update(loop);
		}
	}

	// 音長なしの音符を出力したときに呼ぶ
	void useDriver()
	{
		usesCallerDefault |= driverTicks < 0;
		forever.depends |= !forever.set;
		for (auto& loop : loops)
		{
			loop.depends |= !loop.set;
		}
	}
};

enum Expdev
{
	VRC6 = 1,
	VRC7 = 2,
	FDS = 4,
	MMC5 = 8,
	N163 = 16,
	SS5B = 32,
};

class MMLReader
{
private:
	std::stringstream ss;
	std::string sourceText;		// マクロ展開後のssの内容（先読み用のコピー）
	std::map<int, std::pair<int, int>> musicStarts;	// 曲番号→('music番号'直後の読み込み位置, 行番号)
	std::wstring inputPath;
	std::map<int, EnvData> envdata;
	std::map<int, EnvData> vrc7FreqEnvdata;
	std::map<int, std::pair<int, int>> subStarts;
	// Number and the caller's default length in ticks. Only the first one
	// compiled for a number is output; the others only tell their callers how
	// long the call is meant to take.
	std::map<std::pair<int, int>, SubData> subdata;
	std::map<int, int> subPlayed;		// number -> the ticks of the one output
	std::set<int> activeSubs;
	std::vector<unsigned char> subBody;	// 全曲の前に置くサブルーチンのデータ
	int subBase = 0;					// subBodyの先頭アドレス
	std::map<int, NoteMapDif> mapdiflist;
	std::vector<unsigned char>lengthtbl;
	bool octaveReverse = false;
	int v_offset;
	int f_offset;
	int n_offset;
	int t_offset;
	int linenum;
	int deflen;
	int timebase;
	int totalpos;
	std::vector<unsigned char> n163WaveOffsets;
	std::vector<unsigned char> n163WaveLengthRegs;
	std::vector<unsigned char> n163WaveLengthUnits;
	std::map<int, int> n163FreqTableOffsets;
	std::map<int, int> n163FreqTableBaseAddresses;
	std::map<int, int> n163ChannelCounts;
	int n163MaxChannelCount = 8;
	int n163WaveDataSize = 64;
	std::map<int, std::vector<unsigned char>> vrc7Patches;
	std::map<int, int> fdsModSlots;	// @fdsmの番号→詰めた格納位置
	std::map<int, int> songTimebase;	// 曲番号→その曲の#timebase
	bool startMarked = false;			// MMLに!があった

	static constexpr int FDS_WAVE_COUNT = 16;			// ドライバは音色番号の下位4bitで波形を選ぶ
	static constexpr size_t FDS_WAVE_SIZE = 64;
	static constexpr size_t FDS_MOD_SIZE = 32;
	static constexpr int FDS_MOD_MAX_COUNT = 255;		// $ffはモジュレータ無効を表す

	bool skipUntil(std::string_view input);
	bool isDigit(char c);
	bool isHex(char c);
	bool skipSpace();
	bool skipComment();
	bool skipSpaceUntilNextLine();
	bool findStr(std::string_view str);
	bool findStr(std::string_view str, std::string_view exclude);
	bool isNextChar(char c);
	bool isNextStr(std::string_view str);
	bool getc(char& c);
	void syntaxErr();
	bool getMultiDigit(int& d);
	bool getStrInQuote(std::string& str);
	bool getByte(int& h);
	void calcLength(char cmd, std::vector<unsigned char>& data, int& grace, int shorten,
		LengthTiming& timing, bool deflenIsFrames, bool preserveDefaultRest = false);
	static void roundPass(std::vector<unsigned char>& data, const NoteRef& note, const TickFraction& ideal, long long& ticks);
	void pushEnvAssign(std::vector<unsigned char>& data, std::map<int, EnvData>& envdatalist, int envtype, int envnum, int delay, bool ismap, int offset);
	void getAndPushEnvAssign(std::vector<unsigned char>& data, std::map<int, EnvData>& envdatalist, int envtype, int offset);
	void makeLengthTbl(std::vector<unsigned char> &tbl);
	void applyTimebaseAt(int endpos);
	void checkSettingsOutsideBraces();
	void readMacro(std::map<std::string, std::string, cmpByStringLength>& macrolist);
	void replaceMacro(std::map<std::string, std::string, cmpByStringLength>& macrolist, std::stringstream& ss);
	void readDifinitions();
	void readN163ChannelCounts();
	void readSubRoutine();
	const SubData& compileSub(int number, int inherited);
	void readEnvelope(int& envsize);
	void readBrackets(int startpos, int trackheadsize, std::vector<unsigned char>& trhead, std::vector<unsigned char>& trbody, int& tone, int n163ChannelCount = 8, SubData* result = nullptr);
	void readWaveData(std::vector<unsigned char>& out);
	void readModData(std::vector<unsigned char>& out);
	void readVrc7Patch();
	void getCmdArgs(CommandArgs& args);
	bool getNoteNumber(int& nn);
	void applyStart();
	void pushPlayData(std::vector<unsigned char>& data, int music);

public:
	std::string title;
	std::string artist;
	std::string copyright;
	std::vector<int> musiclist;			//曲番号とn曲目の対応リスト（番号順）。呼び出し時に逆引きする。
	std::map<int, DpcmInfo> dpcmlist;
	std::vector<unsigned char> seqdata;
	int dpcmoffset;
	int expdevice;
	StartOption startOption;
	int startIndex = 0;		// 最初に再生する曲（musiclistの位置）
	int startMusic = -1;	// 途中から再生する曲番号。-1なら途中から再生しない
	long long startTick = 0;

	MMLReader();
	MMLReader(std::wstring& input);
	~MMLReader();

	void readMML();
};

