#include "FileWriter.h"

#include <bit>

static char neshead[]{
    0x4e, 0x45, 0x53, 0x1a, 0x02, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
};

static char nsfhead[]{
    0x4e, 0x45, 0x53, 0x4d, 0x1a, 0x01, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x41, 0x1a,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x4e, 0x20, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
};

static char fdshead[]{
    0x46, 0x44, 0x53, 0x1a, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
};


static char kyodaku[]{
    0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x17, 0x12, 0x17, 0x1d, 0x0e,
    0x17, 0x0d, 0x18, 0x24, 0x28, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24,
    0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x0f, 0x0a, 0x16, 0x12, 0x15, 0x22, 0x24, 0x0c, 0x18,
    0x16, 0x19, 0x1e, 0x1d, 0x0e, 0x1b, 0x24, 0x1d, 0x16, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24,
    0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24,
    0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24, 0x24,
    0x24, 0x24, 0x1d, 0x11, 0x12, 0x1c, 0x24, 0x19, 0x1b, 0x18, 0x0d, 0x1e, 0x0c, 0x1d, 0x24, 0x12,
    0x1c, 0x24, 0x16, 0x0a, 0x17, 0x1e, 0x0f, 0x0a, 0x0c, 0x1d, 0x1e, 0x1b, 0x0e, 0x0d, 0x24, 0x24,
    0x24, 0x24, 0x0a, 0x17, 0x0d, 0x24, 0x1c, 0x18, 0x15, 0x0d, 0x24, 0x0b, 0x22, 0x24, 0x17, 0x12,
    0x17, 0x1d, 0x0e, 0x17, 0x0d, 0x18, 0x24, 0x0c, 0x18, 0x27, 0x15, 0x1d, 0x0d, 0x26, 0x24, 0x24,
    0x24, 0x24, 0x18, 0x1b, 0x24, 0x0b, 0x22, 0x24, 0x18, 0x1d, 0x11, 0x0e, 0x1b, 0x24, 0x0c, 0x18,
    0x16, 0x19, 0x0a, 0x17, 0x22, 0x24, 0x1e, 0x17, 0x0d, 0x0e, 0x1b, 0x24, 0x24, 0x24, 0x24, 0x24,
    0x24, 0x24, 0x15, 0x12, 0x0c, 0x0e, 0x17, 0x1c, 0x0e, 0x24, 0x18, 0x0f, 0x24, 0x17, 0x12, 0x17,
    0x1d, 0x0e, 0x17, 0x0d, 0x18, 0x24, 0x0c, 0x18, 0x27, 0x15, 0x1d, 0x0d, 0x26, 0x26, 0x24, 0x24,
};

namespace
{
    constexpr int musicBankSize = 0x2000;
    // VRC6 maps a whole 16KB PRG bank at $8000-$BFFF, so its music banks can use all of it.
    constexpr int vrc6MusicBankSize = 0x4000;

    int readSequenceWord(const std::vector<unsigned char>& data, int pos)
    {
        return static_cast<int>(data[pos]) | (static_cast<int>(data[pos + 1]) << 8);
    }

    void writeSequenceWord(std::vector<unsigned char>& data, int pos, int value)
    {
        data[pos] = static_cast<unsigned char>(value);
        data[pos + 1] = static_cast<unsigned char>(value >> 8);
    }

    struct SequenceLayout
    {
        int commonEnd;
        std::vector<int> musicStart;
        std::vector<int> musicEnd;
    };

    SequenceLayout analyzeSequenceLayout(const std::vector<unsigned char>& seqdata, int musicnum)
    {
        if (musicnum < 1 || seqdata.size() < static_cast<size_t>(musicnum * 2))
        {
            std::cerr << "Invalid sequence data." << std::endl;
            exit(1);
        }

        SequenceLayout layout;
        layout.commonEnd = static_cast<int>(seqdata.size());
        for (int i = 0; i < musicnum; i++)
        {
            const int address = readSequenceWord(seqdata, i * 2);
            layout.musicStart.push_back(address);
            if (address < layout.commonEnd)
            {
                layout.commonEnd = address;
            }
        }

        if (layout.commonEnd < musicnum * 2)
        {
            std::cerr << "Invalid sequence address." << std::endl;
            exit(1);
        }

        for (const int start : layout.musicStart)
        {
            int end = static_cast<int>(seqdata.size());
            for (const int address : layout.musicStart)
            {
                if (address > start && address < end)
                {
                    end = address;
                }
            }
            if (start < layout.commonEnd || start >= end || end > static_cast<int>(seqdata.size()))
            {
                std::cerr << "Invalid sequence address." << std::endl;
                exit(1);
            }
            layout.musicEnd.push_back(end);
        }
        return layout;
    }

    bool canUseFlatTrackBanks(const std::vector<unsigned char>& seqdata, int musicnum, int bankCapacity = musicBankSize)
    {
        const auto layout = analyzeSequenceLayout(seqdata, musicnum);
        for (size_t music = 0; music < layout.musicStart.size(); music++)
        {
            const int bankSize = layout.commonEnd + layout.musicEnd[music] - layout.musicStart[music];
            if (bankSize > bankCapacity)
            {
                return false;
            }
        }
        return true;
    }

    std::vector<std::vector<unsigned char>> makeFlatTrackBanks(
        const std::vector<unsigned char>& seqdata, int musicnum, int bankCapacity = musicBankSize)
    {
        const auto layout = analyzeSequenceLayout(seqdata, musicnum);
        std::vector<std::vector<unsigned char>> banks;
        for (size_t music = 0; music < layout.musicStart.size(); music++)
        {
            const int oldStart = layout.musicStart[music];
            const int oldEnd = layout.musicEnd[music];
            std::vector<unsigned char> bank(seqdata.begin(), seqdata.begin() + layout.commonEnd);
            for (int i = 0; i < musicnum; i++)
            {
                writeSequenceWord(bank, i * 2, layout.commonEnd);
            }
            bank.insert(bank.end(), seqdata.begin() + oldStart, seqdata.begin() + oldEnd);

            int oldHeader = oldStart;
            int newHeader = layout.commonEnd;
            while (oldHeader < oldEnd && seqdata[oldHeader] != 0xff)
            {
                if (oldHeader + 3 >= oldEnd)
                {
                    std::cerr << "Invalid track header." << std::endl;
                    exit(1);
                }
                const int oldTrackAddress = readSequenceWord(seqdata, oldHeader + 2);
                const int newTrackAddress = layout.commonEnd + oldTrackAddress - oldStart;
                if (oldTrackAddress < oldStart || newTrackAddress >= static_cast<int>(bank.size()))
                {
                    std::cerr << "Invalid track address." << std::endl;
                    exit(1);
                }
                writeSequenceWord(bank, newHeader + 2, newTrackAddress);
                oldHeader += 4;
                newHeader += 4;
            }
            if (oldHeader >= oldEnd || bank.size() > static_cast<size_t>(bankCapacity))
            {
                std::cerr << "Invalid track header." << std::endl;
                exit(1);
            }
            bank.resize(bankCapacity, 0);
            banks.push_back(std::move(bank));
        }
        return banks;
    }
}

FileWriter::FileWriter()
{

}

FileWriter::FileWriter(std::wstring& path, MMLReader& reader)
{
    outputPath = path;
    title = reader.title;
    artist = reader.artist;
    copyright = reader.copyright;
    musicnum = reader.musiclist.size();
    dpcmoffset = reader.dpcmoffset;
    dpcmlist = reader.dpcmlist;
    seqdata = reader.seqdata;
    expdevice = reader.expdevice;
    startIndex = reader.startIndex;
}

void FileWriter::createBin()
{
    std::ofstream ofs;
    ofs.open(outputPath, std::ofstream::out | std::ofstream::binary);
    if (!ofs)
    {
        std::cerr << "Faild to write file." << std::endl;
        exit(1);
    }

    for (auto it = seqdata.begin(); it != seqdata.end(); it++)
    {
        ofs.write((const char*)&*it, sizeof(char));
        if (!ofs)
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    ofs.close();
}

// Song count and title shown by the DSP player. The driver keeps them after
// this signature (main_nes.s); DSP_TITLE_WIDTH in drv.inc must match.
static const char dspInfoSignature[]{ 'D', 'R', 'F', 'M', 'D', 'S', 'P', 0 };
const int dspTitleWidth = 23;

namespace
{
    bool isValidUtf8(const std::string& text)
    {
        size_t i = 0;
        while (i < text.size())
        {
            const auto ch = static_cast<unsigned char>(text[i]);
            const int length = ch < 0x80 ? 1 : (ch & 0xe0) == 0xc0 ? 2 : (ch & 0xf0) == 0xe0 ? 3 : (ch & 0xf8) == 0xf0 ? 4 : 0;
            if (length == 0 || i + length > text.size())
            {
                return false;
            }
            for (int j = 1; j < length; j++)
            {
                if ((static_cast<unsigned char>(text[i + j]) & 0xc0) != 0x80)
                {
                    return false;
                }
            }
            i += length;
        }
        return true;
    }

    // The DSP font has ASCII $20-$5F: letters become upper case and every
    // other character, such as one multibyte character (UTF-8 or Shift_JIS), becomes '?'.
    std::string makeDspTitle(const std::string& title)
    {
        const bool utf8 = isValidUtf8(title);
        std::string text;
        for (size_t i = 0; i < title.size() && text.size() < dspTitleWidth; i++)
        {
            auto ch = static_cast<unsigned char>(title[i]);
            if (ch >= 0x80)
            {
                if (utf8)
                {
                    while (i + 1 < title.size() && (static_cast<unsigned char>(title[i + 1]) & 0xc0) == 0x80)
                    {
                        i++;
                    }
                }
                else if ((ch >= 0x81 && ch <= 0x9f) || (ch >= 0xe0 && ch <= 0xfc))
                {
                    i++;    // Shift_JISの2バイト文字
                }
                text += '?';
                continue;
            }
            if (ch >= 'a' && ch <= 'z')
            {
                ch -= 'a' - 'A';
            }
            text += (ch >= 0x20 && ch < 0x60) ? static_cast<char>(ch) : '?';
        }
        std::string line(dspTitleWidth, ' ');
        std::copy(text.begin(), text.end(), line.begin() + (dspTitleWidth - text.size()) / 2);
        return line;
    }
}

void FileWriter::patchDspInfo()
{
    std::vector<unsigned char> rom;
    {
        std::ifstream ifs(outputPath, std::ifstream::in | std::ifstream::binary);
        rom.assign(std::istreambuf_iterator<char>(ifs), std::istreambuf_iterator<char>());
        if (!ifs.eof() && !ifs)
        {
            std::cerr << "Faild to read file." << std::endl;
            exit(1);
        }
    }

    auto pos = std::search(rom.begin(), rom.end(), std::begin(dspInfoSignature), std::end(dspInfoSignature),
        [](unsigned char a, char b) { return a == static_cast<unsigned char>(b); });
    const size_t infoSize = sizeof(dspInfoSignature) + 1 + dspTitleWidth + 1;
    if (pos == rom.end() || static_cast<size_t>(rom.end() - pos) < infoSize)
    {
        std::cerr << "Invalid DSP driver." << std::endl;
        exit(1);
    }

    // drv_sndreq doubles the song number to read the song table.
    if (musicnum < 1 || musicnum > 128)
    {
        std::cerr << "Song count must be 1 to 128 for DSP output." << std::endl;
        exit(1);
    }

    pos += sizeof(dspInfoSignature);
    *pos++ = static_cast<unsigned char>(musicnum);
    const auto line = makeDspTitle(title);
    pos = std::copy(line.begin(), line.end(), pos);
    *pos = static_cast<unsigned char>(startIndex);    // 起動時に再生する曲

    std::ofstream ofs(outputPath, std::ofstream::out | std::ofstream::binary);
    ofs.write(reinterpret_cast<const char*>(rom.data()), rom.size());
    if (!ofs)
    {
        std::cerr << "Faild to write file." << std::endl;
        exit(1);
    }
}

void FileWriter::createFds()
{
    writeFds();
    patchDspInfo();
}

void FileWriter::createNes()
{
    writeNes();
    patchDspInfo();
}

void FileWriter::writeFds()
{
    std::wstring dir;
    Utils::GetModuleDir(dir);
    std::wstring drv = dir + L"bin\\dsp_fds_code.bin";
    std::wstring chr = dir + L"bin\\dsp_fds_chr.bin";
    std::wstring vec = dir + L"bin\\dsp_fds_vector.bin";

    const int fdssidesize = 65500;
    const int dpcmaddr = 0xc000;
    const int dpcmend = 0xdffa;
    const int prgaddr = 0x6000;
    const int chraddr = 0x0000;
    const int vecaddr = 0xdffa;

    auto readFile = [](const std::wstring& path)
    {
        std::vector<unsigned char> data;
        std::ifstream ifs;
        ifs.open(path, std::ifstream::in | std::ifstream::binary);
        if (!ifs)
        {
            std::cerr << "Faild to open dsp file." << std::endl;
            exit(1);
        }

        char c;
        while (true)
        {
            ifs.read(&c, sizeof(char));
            if (!ifs.eof())
            {
                data.push_back((unsigned char)c);
            }
            else
            {
                break;
            }
        }

        return data;
    };

    auto drvdata = readFile(drv);
    auto chrdata = readFile(chr);
    auto vecdata = readFile(vec);

    std::vector<unsigned char> dpcmdata;

    std::ifstream ifsd;
    int dpcmsize = 0;
    char c;

    for (const auto& [n, file] : dpcmlist)
    {
        dpcmsize += file.size;
    }

    if (dpcmaddr + dpcmsize + dpcmoffset > dpcmend)
    {
        std::cerr << "DPCM data size has reached maximum." << std::endl;
        std::cerr << "DPCM data : " << dpcmsize << " bytes, Max : " << dpcmend - dpcmoffset - dpcmaddr << " bytes" << std::endl;
        exit(1);
    }

    for (const auto& [n, file] : dpcmlist)
    {
        ifsd.open(std::filesystem::path(file.path), std::ifstream::binary);

        for (int i = 0; i < file.size; i++)
        {
            if (ifsd)
            {
                ifsd.read(&c, sizeof(char));
                dpcmdata.push_back((unsigned char)c);
            }
            else
            {
                std::cerr << "Faild to read DPCM file." << std::endl;
                exit(1);
            }
        }

        ifsd.close();
    }

    std::vector<unsigned char> prgdata;
    prgdata.insert(prgdata.end(), drvdata.begin(), drvdata.end());
    prgdata.insert(prgdata.end(), seqdata.begin(), seqdata.end());

    if (prgaddr + prgdata.size() > dpcmaddr + dpcmoffset)
    {
        std::cerr << "Sequence data size has reached maximum." << std::endl;
        std::cerr << "Seq data : " << seqdata.size() << " bytes, Max : " << dpcmaddr + dpcmoffset - (prgaddr + drvdata.size()) << " bytes" << std::endl;
        exit(1);
    }

    while (prgaddr + prgdata.size() < dpcmaddr + dpcmoffset)
    {
        prgdata.push_back(0);
    }

    prgdata.insert(prgdata.end(), dpcmdata.begin(), dpcmdata.end());

    if (prgaddr + prgdata.size() > vecaddr)
    {
        std::cerr << "DPCM data size has reached maximum." << std::endl;
        std::cerr << "DPCM data : " << dpcmsize << " bytes, Max : " << vecaddr - dpcmoffset - dpcmaddr << " bytes" << std::endl;
        exit(1);
    }

    while (prgaddr + prgdata.size() < vecaddr)
    {
        prgdata.push_back(0);
    }

    prgdata.insert(prgdata.end(), vecdata.begin(), vecdata.end());

    struct FdsFile
    {
        unsigned char number;
        unsigned char id;
        const char* name;
        int address;
        unsigned char type;
        std::vector<unsigned char> data;
    };

    std::vector<unsigned char> hackdata(0xe0, 0);
    const unsigned char nmihack[]{
        0x48, 0xa9, 0x00, 0x8d, 0x00, 0x20, 0xa9, 0x0f,
        0x8d, 0xfe, 0x01, 0xa9, 0x01, 0x8d, 0xff, 0x01,
        0xa9, 0x6c, 0x8d, 0x10, 0x01, 0xa9, 0xfc, 0x8d,
        0x11, 0x01, 0xa9, 0xdf, 0x8d, 0x12, 0x01, 0xa9,
        0xef, 0x8d, 0xfa, 0xdf, 0xa9, 0x35, 0x8d, 0x02,
        0x01, 0xa9, 0xac, 0x8d, 0x04, 0x01, 0x68, 0x40
    };
    std::copy(std::begin(nmihack), std::end(nmihack), hackdata.begin() + 0xa0);
    hackdata[0xda] = 0xc0;
    hackdata[0xdb] = 0xdf;

    std::vector<unsigned char> gotonmi(0x100, 0);
    for (int i = 8; i <= 0xf0; i += 8)
    {
        gotonmi[i] = 0x90;
    }

    std::vector<FdsFile> files;
    files.push_back({ 0, 0, "HACK-PRG", 0xdf20, 0, hackdata });
    files.push_back({ 1, 0, "GOTO-NMI", 0x2000, 0, gotonmi });
    files.push_back({ 2, 0, "FCDSPPRG", prgaddr, 0, prgdata });
    files.push_back({ 3, 0, "FCDSPCHR", chraddr, 1, chrdata });
    const unsigned char lastFileId = files.back().id;
    const unsigned char visibleFileCount = (unsigned char)files.size();

    std::vector<unsigned char> side;
    auto pushByte = [&side](unsigned char value)
    {
        side.push_back(value);
    };
    auto pushWord = [&side](int value)
    {
        side.push_back((unsigned char)(value & 0xff));
        side.push_back((unsigned char)((value >> 8) & 0xff));
    };
    auto pushString = [&side](const char* text, int length)
    {
        for (int i = 0; i < length; i++)
        {
            side.push_back((unsigned char)text[i]);
        }
    };

    pushByte(0x01);
    pushString("*NINTENDO-HVC*", 14);
    pushByte(0x01);
    pushString("FDS", 3);
    pushByte(0x20);
    pushByte(0x00);
    pushByte(0x00);
    pushByte(0x00);
    pushByte(0x00);
    pushByte(0x00);
	pushByte(lastFileId);   // 最初に読み込むファイル（すべてのファイルを読み込む）
    for (int i = 0; i < 5; i++)
    {
        pushByte(0xff);
    }
    pushByte(0x61);     // 製造年月日
    pushByte(0x01);
    pushByte(0x01);
    pushByte(0x49);
    pushByte(0x61);
    pushByte(0x00);
    pushByte(0x00);
    pushByte(0x02);
    for (int i = 0; i < 5; i++)
    {
        pushByte(0x00);
    }
    pushByte(0x61);     // 書き換え年月日
    pushByte(0x01);
    pushByte(0x01);
    pushByte(0x00);
    pushByte(0x80);
    pushByte(0x00);
    pushByte(0x00);
    pushByte(0x07);
    pushByte(0x00);
    pushByte(0x00);
    pushByte(0x00);
    pushByte(0x00);

    pushByte(0x02);
	pushByte(visibleFileCount);

    for (const auto& file : files)
    {
        pushByte(0x03);
        pushByte(file.number);
        pushByte(file.id);
        pushString(file.name, 8);
        pushWord(file.address);
        pushWord((int)file.data.size());
        pushByte(file.type);

        pushByte(0x04);
        side.insert(side.end(), file.data.begin(), file.data.end());
    }

    if (side.size() > fdssidesize)
    {
        std::cerr << "FDS disk side size has reached maximum." << std::endl;
        std::cerr << "FDS side : " << side.size() << " bytes, Max : " << fdssidesize << " bytes" << std::endl;
        exit(1);
    }

    while (side.size() < fdssidesize)
    {
        side.push_back(0);
    }

    std::ofstream ofs;
    ofs.open(outputPath, std::ofstream::out | std::ofstream::binary);
    if (!ofs)
    {
        std::cerr << "Faild to write file." << std::endl;
        exit(1);
    }

    for (const auto& h : fdshead)
    {
        ofs.write(&h, sizeof(char));
    }

    for (const auto& s : side)
    {
        ofs.write((const char*)&s, sizeof(char));
    }

    ofs.close();
}


void FileWriter::writeNes()
{
    std::ifstream ifs;
    std::wstring dir;
    Utils::GetModuleDir(dir);
    std::wstring drv = dir;
    std::wstring data = dir;
    const int trackBankSize = (expdevice & Expdev::VRC6) ? vrc6MusicBankSize : musicBankSize;
    const bool flatTrackData = canUseFlatTrackBanks(seqdata, musicnum, trackBankSize);

    if (expdevice & Expdev::VRC6)
    {
        drv += flatTrackData ? L"bin\\dsp_vrc6_flat_code.bin" : L"bin\\dsp_vrc6_code.bin";
        data += flatTrackData ? L"bin\\dsp_vrc6_flat_data.bin" : L"bin\\dsp_vrc6_data.bin";
    }
    else if (expdevice & Expdev::VRC7)
    {
        drv += flatTrackData ? L"bin\\dsp_vrc7_flat_code.bin" : L"bin\\dsp_vrc7_code.bin";
        data += flatTrackData ? L"bin\\dsp_vrc7_flat_data.bin" : L"bin\\dsp_vrc7_data.bin";
    }
    else if (expdevice & Expdev::FDS)
    {
        std::cerr << "FDS is not supported by NES file output." << std::endl;
        exit(1);
    }
    else if (expdevice & Expdev::MMC5)
    {
        drv += flatTrackData ? L"bin\\dsp_mmc5_flat_code.bin" : L"bin\\dsp_mmc5_code.bin";
        data += flatTrackData ? L"bin\\dsp_mmc5_flat_data.bin" : L"bin\\dsp_mmc5_data.bin";
    }
    else if (expdevice & Expdev::N163)
    {
        drv += flatTrackData ? L"bin\\dsp_n163_flat_code.bin" : L"bin\\dsp_n163_code.bin";
        data += flatTrackData ? L"bin\\dsp_n163_flat_data.bin" : L"bin\\dsp_n163_data.bin";
    }
    else if (expdevice & Expdev::SS5B)
    {
        drv += flatTrackData ? L"bin\\dsp_ss5b_flat_code.bin" : L"bin\\dsp_ss5b_code.bin";
        data += flatTrackData ? L"bin\\dsp_ss5b_flat_data.bin" : L"bin\\dsp_ss5b_data.bin";
    }
    else
    {
        //2A03 with MMC3 banking
        drv += flatTrackData ? L"bin\\dsp_mmc3_flat_code.bin" : L"bin\\dsp_mmc3_code.bin";
		data += flatTrackData ? L"bin\\dsp_mmc3_flat_data.bin" : L"bin\\dsp_mmc3_data.bin";
    }


    auto drvsize = Utils::GetFileSize(drv);

    ifs.open(drv, std::ifstream::in | std::ifstream::binary);
    if (!ifs)
    {
        std::cerr << "Faild to open dsp code." << std::endl;
        exit(1);
    }

    std::ofstream ofs;
    ofs.open(outputPath, std::ofstream::out | std::ofstream::binary);
    if (!ofs)
    {
        std::cerr << "Faild to write file." << std::endl;
        exit(1);
    }

    char c;
    int nesheadsize = 0x10;
    size_t dpcmaddr = 0x4000 + nesheadsize;
    size_t dpcmend = 0x7eb0 + nesheadsize;

    if (expdevice & Expdev::VRC6)
    {
        neshead[0x04] = 0x02; //PRG16K x2
        neshead[0x06] = 0x81; //VRC6
		neshead[0x07] = 0x10; //VRC6
	}
    else if (expdevice & Expdev::VRC7)
    {
        neshead[0x04] = 0x10; //PRG16K x16
        neshead[0x06] = 0x51; //VRC7 (Mapper 85), vertical mirroring
        neshead[0x07] = 0x50;
    }
    else if (expdevice & Expdev::MMC5)
    {
        neshead[0x04] = 0x02; //PRG16K x2
        neshead[0x06] = 0x51; //MMC5
		neshead[0x07] = 0x0;  //MMC5
    }
    else if (expdevice & Expdev::SS5B)
    {
        neshead[0x04] = 0x02; //PRG16K x2
        neshead[0x06] = 0x51; //Sunsoft FME-7 / 5B
		neshead[0x07] = 0x40;
    }
    else if (expdevice & Expdev::N163)
    {
        neshead[0x04] = 0x02; //PRG16K x2
        neshead[0x06] = 0x31; //N163
		neshead[0x07] = 0x10;
    }
    else
    {
        neshead[0x04] = 0x02;
        neshead[0x06] = 0x41; //MMC3, vertical mirroring
        neshead[0x07] = 0x00;
    }

    const bool mmc3Banked = expdevice == 0;
    const bool bankedDsp = mmc3Banked || (expdevice & (Expdev::VRC6 | Expdev::VRC7 | Expdev::MMC5 | Expdev::SS5B | Expdev::N163));
    if (bankedDsp)
    {
        const int musicbanksize = 0x2000;
        const int fixedprgsize = 0x2000;
        const bool vrc6Banked = expdevice & Expdev::VRC6;
        const bool vrc7Banked = expdevice & Expdev::VRC7;
        const bool n163Banked = expdevice & Expdev::N163;
        const bool fullDpcmRange = mmc3Banked || (expdevice & (Expdev::MMC5 | Expdev::SS5B));
        const int fixedDataSize = n163Banked ? fixedprgsize : (mmc3Banked ? 0x15c : 0x150);
        const int firstMusicBank = vrc6Banked ? 0 : (vrc7Banked ? 2 : 1);
        const int fixedcodesize = vrc6Banked ? 0 : musicbanksize;

        if (drvsize > musicbanksize)
        {
            std::cerr << "DSP driver size has reached banked-code maximum." << std::endl;
            std::cerr << "Driver data : " << drvsize << " bytes, Max : " << fixedcodesize << " bytes" << std::endl;
            exit(1);
        }

        auto readWord = [](const std::vector<unsigned char>& bytes, int pos)
        {
            return static_cast<int>(bytes[pos]) | (static_cast<int>(bytes[pos + 1]) << 8);
        };
        auto writeWord = [](std::vector<unsigned char>& bytes, int pos, int value)
        {
            bytes[pos] = value & 0xff;
            bytes[pos + 1] = (value >> 8) & 0xff;
        };

        if (musicnum < 1 || seqdata.size() < static_cast<size_t>(musicnum * 2))
        {
            std::cerr << "Invalid sequence data." << std::endl;
            exit(1);
        }

        std::vector<int> musicaddr;
        for (int i = 0; i < musicnum; i++)
        {
            musicaddr.push_back(readWord(seqdata, i * 2));
        }
        int commonend = static_cast<int>(seqdata.size());
        for (const auto& addr : musicaddr)
        {
            if (addr < commonend)
            {
                commonend = addr;
            }
        }

        struct MusicBanks
        {
            std::vector<unsigned char> first;
            std::vector<std::vector<unsigned char>> additional;
        };
        int nextAdditionalBank = firstMusicBank + musicnum;

        auto makeMusicBanks = [&](int music) -> MusicBanks
        {
            int oldstart = musicaddr[music];
            int oldend = static_cast<int>(seqdata.size());
            for (const auto& addr : musicaddr)
            {
                if (addr > oldstart && addr < oldend)
                {
                    oldend = addr;
                }
            }
            if (oldstart < commonend || oldend > static_cast<int>(seqdata.size()))
            {
                std::cerr << "Invalid sequence address." << std::endl;
                exit(1);
            }

            int pos = oldstart;
            std::vector<int> trackaddr;
            while (pos < oldend && seqdata[pos] != 0xff)
            {
                if (pos + 3 >= oldend)
                {
                    std::cerr << "Invalid track header." << std::endl;
                    exit(1);
                }
                trackaddr.push_back(readWord(seqdata, pos + 2));
                pos += 4;
            }
            if (trackaddr.empty() || pos >= oldend)
            {
                std::cerr << "Invalid track header." << std::endl;
                exit(1);
            }

            int oldTrackDataStart = *std::min_element(trackaddr.begin(), trackaddr.end());
            if (oldTrackDataStart <= pos || oldTrackDataStart > oldend)
            {
                std::cerr << "Invalid track address." << std::endl;
                exit(1);
            }

            std::vector<int> trackbank{ firstMusicBank + music };
            for (size_t i = 1; i < trackaddr.size(); i++)
            {
                trackbank.push_back(nextAdditionalBank++);
            }

            const int newstart = commonend;
            const int newTrackDataStart = newstart + (oldTrackDataStart - oldstart) + static_cast<int>(trackaddr.size());
            MusicBanks result;
            for (size_t track = 0; track < trackaddr.size(); track++)
            {
                int trackend = oldend;
                for (const auto& addr : trackaddr)
                {
                    if (addr > trackaddr[track] && addr < trackend)
                    {
                        trackend = addr;
                    }
                }

                std::vector<unsigned char> bank(seqdata.begin(), seqdata.begin() + commonend);
                for (int i = 0; i < musicnum; i++)
                {
                    writeWord(bank, i * 2, newstart);
                }
                int headerpos = oldstart;
                while (seqdata[headerpos] != 0xff)
                {
                    bank.push_back(seqdata[headerpos]);
                    bank.push_back(seqdata[headerpos + 1]);
                    bank.push_back(newTrackDataStart & 0xff);
                    bank.push_back((newTrackDataStart >> 8) & 0xff);
                    bank.push_back(trackbank[(headerpos - oldstart) / 4]);
                    headerpos += 4;
                }
                bank.insert(bank.end(), seqdata.begin() + headerpos, seqdata.begin() + oldTrackDataStart);
                bank.insert(bank.end(), seqdata.begin() + trackaddr[track], seqdata.begin() + trackend);
                if (bank.size() > static_cast<size_t>(trackBankSize))
                {
                    std::cerr << "Sequence data size has reached maximum for a track." << std::endl;
                    std::cerr << "Track data : " << bank.size() << " bytes, Max : " << trackBankSize << " bytes" << std::endl;
                    exit(1);
                }
                bank.resize(trackBankSize, 0);
                if (track == 0)
                {
                    result.first = std::move(bank);
                }
                else
                {
                    result.additional.push_back(std::move(bank));
                }
            }
            return result;
        };

        std::vector<MusicBanks> musicbanks;
        if (flatTrackData)
        {
            for (auto& bank : makeFlatTrackBanks(seqdata, musicnum, trackBankSize))
            {
                musicbanks.push_back({ std::move(bank), {} });
            }
        }
        else
        {
            for (int i = 0; i < musicnum; i++)
            {
                musicbanks.push_back(makeMusicBanks(i));
            }
        }

        auto loadDpcmData = [&](int capacity)
        {
            std::vector<unsigned char> dpcmdata(capacity, 0);
            int dpcmpos = dpcmoffset;
            for (const auto& [n, file] : dpcmlist)
            {
                if (dpcmpos + file.size > capacity)
                {
                    std::cerr << "DPCM data size has reached maximum." << std::endl;
                    exit(1);
                }
                std::ifstream dpcmifs(std::filesystem::path(file.path), std::ifstream::binary);
                dpcmifs.read(reinterpret_cast<char*>(dpcmdata.data() + dpcmpos), file.size);
                if (!dpcmifs)
                {
                    std::cerr << "Faild to read DPCM file." << std::endl;
                    exit(1);
                }
                dpcmpos += file.size;
            }
            return dpcmdata;
        };

        auto writeBank = [&](const std::vector<unsigned char>& bank)
        {
            ofs.write(reinterpret_cast<const char*>(bank.data()), bank.size());
        };

        if (vrc7Banked)
        {
            // VRC7 selects 8KB PRG banks with 6 bits, so PRG ROM can be up to 512KB.
            // Use 256KB when the music fits; the driver maps DPCM from bank 62, which mirrors to 30 there.
            // Layout: DSP code, reserved bank, music slots, DPCM bank, fixed bank.
            const int maxPrgBankCount = 64;
            const int prgBankCount = (nextAdditionalBank + 2 <= 32) ? 32 : maxPrgBankCount;
            const int musicSlotCount = prgBankCount - firstMusicBank - 2;
            if (nextAdditionalBank > firstMusicBank + musicSlotCount)
            {
                std::cerr << "DSP PRG bank count has reached mapper maximum." << std::endl;
                std::cerr << "Music banks : " << nextAdditionalBank - firstMusicBank << ", Max : " << musicSlotCount << std::endl;
                exit(1);
            }
            neshead[0x04] = prgBankCount / 2;
            for (const auto& h : neshead)
            {
                ofs.write(&h, sizeof(char));
            }

            std::vector<unsigned char> dspBank(musicbanksize, 0);
            ifs.read(reinterpret_cast<char*>(dspBank.data()), dspBank.size());
            if (ifs.gcount() != dspBank.size())
            {
                std::cerr << "Invalid VRC7 DSP display driver." << std::endl;
                exit(1);
            }
            writeBank(dspBank);

            std::vector<unsigned char> padding(musicbanksize, 0);
            writeBank(padding); // Bank 1 is reserved; DSP song requests start at bank 2.
            int writtenSlots = 0;
            auto writeVrc7Music = [&](const std::vector<unsigned char>& bank)
            {
                writeBank(bank);
                writtenSlots++;
            };
            for (const auto& banks : musicbanks)
            {
                writeVrc7Music(banks.first);
            }
            for (const auto& banks : musicbanks)
            {
                for (const auto& bank : banks.additional)
                {
                    writeVrc7Music(bank);
                }
            }
            while (writtenSlots < musicSlotCount)
            {
                writeBank(padding);
                writtenSlots++;
            }

            auto dpcmdata = loadDpcmData(musicbanksize);
            writeBank(dpcmdata);

            std::vector<unsigned char> fixedData;
            std::ifstream ifsc(data, std::ifstream::in | std::ifstream::binary);
            while (ifsc.read(&c, sizeof(char)))
            {
                fixedData.push_back(static_cast<unsigned char>(c));
            }
            if (fixedData.size() < fixedprgsize)
            {
                std::cerr << "Invalid VRC7 DSP fixed driver." << std::endl;
                exit(1);
            }
            ofs.write(reinterpret_cast<const char*>(fixedData.data()), fixedprgsize);
            ofs.write(reinterpret_cast<const char*>(fixedData.data() + fixedprgsize), fixedData.size() - fixedprgsize);
            if (!ofs)
            {
                std::cerr << "Faild to write file." << std::endl;
                exit(1);
            }
            ofs.close();
            return;
        }

        if (vrc6Banked)
        {
            const int musicSlotCount = 15;
            if (nextAdditionalBank > musicSlotCount)
            {
                std::cerr << "DSP PRG bank count has reached mapper maximum." << std::endl;
                exit(1);
            }
            neshead[0x04] = 0x10;
            for (const auto& h : neshead)
            {
                ofs.write(&h, sizeof(char));
            }
            std::vector<unsigned char> padding(musicbanksize, 0);
            int writtenSlots = 0;
            // Each slot is one 16KB bank at $8000-$BFFF, filled by a single music bank.
            auto writeVrc6Music = [&](const std::vector<unsigned char>& bank)
            {
                writeBank(bank);
                writtenSlots++;
            };
            for (const auto& banks : musicbanks)
            {
                writeVrc6Music(banks.first);
            }
            for (const auto& banks : musicbanks)
            {
                for (const auto& bank : banks.additional)
                {
                    writeVrc6Music(bank);
                }
            }
            while (writtenSlots < musicSlotCount)
            {
                writeBank(padding);
                writeBank(padding);
                writtenSlots++;
            }
            auto dpcmdata = loadDpcmData(musicbanksize);
            writeBank(dpcmdata);

            std::vector<unsigned char> fixedBank(fixedprgsize, 0);
            ifs.read(reinterpret_cast<char*>(fixedBank.data()), fixedBank.size());
            if (ifs.gcount() != fixedBank.size())
            {
                std::cerr << "Invalid DSP fixed driver." << std::endl;
                exit(1);
            }
            writeBank(fixedBank);

            std::ifstream ifsc(data, std::ifstream::in | std::ifstream::binary);
            while (ifsc.read(&c, sizeof(char)))
            {
                ofs.write(&c, sizeof(char));
            }
            if (!ofs)
            {
                std::cerr << "Faild to write file." << std::endl;
                exit(1);
            }
            ofs.close();
            return;
        }

        int prgBankCount = nextAdditionalBank + 2;
        if (mmc3Banked)
        {
            // Keep the fixed banks at the end of a power-of-two PRG ROM.
            prgBankCount = static_cast<int>(std::bit_ceil(static_cast<unsigned int>(prgBankCount)));
        }
        else
        {
            prgBankCount += prgBankCount & 1;
        }
        const int bankLimit = (expdevice & Expdev::VRC6) ? 0x20 :
            (expdevice & Expdev::MMC5) ? 0x80 : 0x40;
        if (prgBankCount > bankLimit)
        {
            std::cerr << "DSP PRG bank count has reached mapper maximum." << std::endl;
            exit(1);
        }

        neshead[0x04] = prgBankCount / 2;
        for (const auto& h : neshead)
        {
            ofs.write(&h, sizeof(char));
        }

        for (int i = 0; i < fixedcodesize; i++)
        {
            ifs.read(&c, sizeof(char));
            if (ifs)
            {
                ofs.write(&c, sizeof(char));
            }
            else
            {
                c = 0;
                ofs.write(&c, sizeof(char));
            }
        }
        for (const auto& banks : musicbanks)
        {
            writeBank(banks.first);
        }
        for (const auto& banks : musicbanks)
        {
            for (const auto& bank : banks.additional)
            {
                writeBank(bank);
            }
        }
        int writtenBanks = nextAdditionalBank;
        const int paddingEnd = prgBankCount - 2;
        while (writtenBanks < paddingEnd)
        {
            std::vector<unsigned char> padding(musicbanksize, 0);
            writeBank(padding);
            writtenBanks++;
        }

        int dpcmCapacity = mmc3Banked ? 0x3ea4 : (fullDpcmRange ? 0x3eb0 : musicbanksize);
        auto dpcmdata = loadDpcmData(dpcmCapacity);
        std::vector<unsigned char> dpcmLower(dpcmdata.begin(), dpcmdata.begin() + musicbanksize);
        writeBank(dpcmLower);

        std::vector<unsigned char> fixedData;
        std::ifstream ifsc(data, std::ifstream::in | std::ifstream::binary);
        while (ifsc.read(&c, sizeof(char)))
        {
            fixedData.push_back(static_cast<unsigned char>(c));
        }
        if (fixedData.size() < fixedDataSize)
        {
            std::cerr << "Invalid DSP fixed data." << std::endl;
            exit(1);
        }
        std::vector<unsigned char> fixedBank(fixedprgsize, 0);
        if (fullDpcmRange)
        {
            std::copy(dpcmdata.begin() + musicbanksize, dpcmdata.end(), fixedBank.begin());
        }
        std::copy(fixedData.begin(), fixedData.begin() + fixedDataSize,
            fixedBank.begin() + fixedprgsize - fixedDataSize);
        writeBank(fixedBank);
        ofs.write(reinterpret_cast<const char*>(fixedData.data() + fixedDataSize), fixedData.size() - fixedDataSize);
        if (!ofs)
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
        ofs.close();
        return;
    }

    if (nesheadsize + drvsize + seqdata.size() > dpcmaddr + dpcmoffset)
    {
        std::cerr << "Sequence data size has reached maximum." << std::endl;
        std::cerr << "Seq data : " << seqdata.size() << " bytes, Max : " << dpcmaddr + dpcmoffset - (nesheadsize + drvsize) << " bytes" << std::endl;
        exit(1);
    }

    for (const auto& h : neshead)
    {
        if (ofs)
        {
            ofs.write(&h, sizeof(char));
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    for (int i = 0; i < drvsize; i++)
    {
        if (ifs && ofs)
        {
            ifs.read(&c, sizeof(char));
            ofs.write(&c, sizeof(char));
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    ifs.close();

    for (const auto& s : seqdata)
    {
        if (ofs)
        {
            ofs.write((const char*)&s, sizeof(char));
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    c = 0;
    for (size_t i = drvsize + nesheadsize + seqdata.size(); i < dpcmaddr + dpcmoffset; i++)
    {
        if (ofs)
        {
            ofs.write(&c, sizeof(char));
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    int dpcmsize = 0;
    std::ifstream ifsd;

    for (const auto& [n, file] : dpcmlist)
    {
        dpcmsize += file.size;
    }

    if (dpcmaddr + dpcmsize + dpcmoffset > dpcmend)
    {
        std::cerr << "DPCM data size has reached maximum." << std::endl;
        std::cerr << "DPCM data : " << dpcmsize << " bytes, Max : " << dpcmend - dpcmoffset - dpcmaddr << " bytes" << std::endl;
        exit(1);
    }

    for (const auto& [n, file] : dpcmlist)
    {
        ifsd.open(std::filesystem::path(file.path), std::ifstream::binary);

        for (int i = 0; i < file.size; i++)
        {
            if (ifsd && ofs)
            {
                ifsd.read(&c, sizeof(char));
                ofs.write(&c, sizeof(char));
            }
            else
            {
                std::cerr << "Faild to write file." << std::endl;
                exit(1);
            }
        }

        ifsd.close();
    }

    c = 0;
    for (size_t i = dpcmaddr + dpcmsize; i < dpcmend; i++)
    {
        if (ofs)
        {
            ofs.write(&c, sizeof(char));
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    std::ifstream ifsc;
    ifsc.open(data, std::ifstream::in | std::ifstream::binary);
    if (!ifs)
    {
        std::cerr << "Faild to open dsp data." << std::endl;
        exit(1);
    }

    while (true)
    {
        if (ifsc && ofs)
        {
            ifsc.read(&c, sizeof(char));
            if (!ifsc.eof())
            {
                ofs.write(&c, sizeof(char));
            }
            else
            {
                break;
            }
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    ifsc.close();
    ofs.close();
}


void FileWriter::createNsf()
{
    std::wstring dir;
    Utils::GetModuleDir(dir);
    const int fixeddrvaddr = 0x8000;
    const int fixeddrvsize = 0x2000;
    const int musicbankaddr = fixeddrvaddr + fixeddrvsize;
    const int musicbanksize = 0x2000;
    const int dpcmbanksize = 0x4000;

    char c;

    nsfhead[0x06] = musicnum; // 曲数
    nsfhead[0x07] = startIndex + 1; // 最初に再生する曲（1から）
    nsfhead[0x08] = 0x00;     // シーケンスデータの開始アドレス
    nsfhead[0x09] = 0x80;
    nsfhead[0x7b] = expdevice;   // 拡張音源

    auto driverPath = [&](bool flat)
    {
        std::wstring drv = dir;
        if (expdevice & Expdev::VRC6)
        {
            drv += flat ? L"bin\\drv_vrc6_flat.bin" : L"bin\\drv_vrc6.bin";
        }
        else if (expdevice & Expdev::VRC7)
        {
            drv += flat ? L"bin\\drv_vrc7_flat.bin" : L"bin\\drv_vrc7.bin";
        }
        else if (expdevice & Expdev::FDS)
        {
            drv += flat ? L"bin\\drv_fds_flat.bin" : L"bin\\drv_fds.bin";
        }
        else if (expdevice & Expdev::MMC5)
        {
            drv += flat ? L"bin\\drv_mmc5_flat.bin" : L"bin\\drv_mmc5.bin";
        }
        else if (expdevice & Expdev::N163)
        {
            drv += flat ? L"bin\\drv_n163_flat.bin" : L"bin\\drv_n163.bin";
        }
        else if (expdevice & Expdev::SS5B)
        {
            drv += flat ? L"bin\\drv_ss5b_flat.bin" : L"bin\\drv_ss5b.bin";
        }
        else
        {
            //2A03
            drv += flat ? L"bin\\drv_flat.bin" : L"bin\\drv.bin";
        }
        return drv;
    };

    struct NsfDriver
    {
        std::vector<unsigned char> image;   // $8000-$9FFFの固定バンク
        int bgmPointer;                     // 曲データのベースアドレスを持つワードのアドレス
        int codeEnd;                        // ドライバの次の空きアドレス
    };

    auto loadDriver = [&](bool flat)
    {
        std::wstring drv = driverPath(flat);
        auto drvsize = Utils::GetFileSize(drv);
        if (drvsize > fixeddrvsize)
        {
            std::cerr << "NSF driver size has reached maximum." << std::endl;
            std::cerr << "Driver data : " << drvsize << " bytes, Max : " << fixeddrvsize << " bytes" << std::endl;
            exit(1);
        }

        std::ifstream drvifs(drv, std::ifstream::in | std::ifstream::binary);
        if (!drvifs)
        {
            std::cerr << "Faild file open driver file." << std::endl;
            exit(1);
        }

        NsfDriver driver;
        driver.image.assign(fixeddrvsize, 0);
        drvifs.read(reinterpret_cast<char*>(driver.image.data()), fixeddrvsize);

        // "DRFMNSF", init, play, BGMポインタのアドレス, ドライバ末尾の次のアドレス
        const auto& md = driver.image;
        const int metadataSize = 15;
        if (drvifs.gcount() < metadataSize ||
            md[0] != 'D' || md[1] != 'R' || md[2] != 'F' || md[3] != 'M' ||
            md[4] != 'N' || md[5] != 'S' || md[6] != 'F')
        {
            std::cerr << "Invalid driver metadata." << std::endl;
            exit(1);
        }
        driver.bgmPointer = md[11] | (md[12] << 8);
        driver.codeEnd = md[13] | (md[14] << 8);
        if (driver.codeEnd < fixeddrvaddr + metadataSize || driver.codeEnd > musicbankaddr ||
            driver.bgmPointer < fixeddrvaddr || driver.bgmPointer + 2 > driver.codeEnd)
        {
            std::cerr << "Invalid driver metadata." << std::endl;
            exit(1);
        }
        return driver;
    };

    // 共通データ（曲アドレス表、波形、エンベロープ、サブルーチンなど）が固定バンクの空きに収まれば、
    // $A000の直前に1つだけ置き、曲バンクごとの複製をなくす。
    // シーケンス中のアドレスはすべてベースアドレスからの相対値なので、
    // ベースを$A000 - 共通データ長にすれば曲バンク側のデータは$A000から始まる。
    const int commonSize = analyzeSequenceLayout(seqdata, musicnum).commonEnd;
    auto commonFits = [&](const NsfDriver& driver)
    {
        return commonSize <= musicbankaddr - driver.codeEnd;
    };

    NsfDriver driver = loadDriver(true);
    bool commonInFixedBank = commonFits(driver);
    bool flatTrackData = canUseFlatTrackBanks(seqdata, musicnum,
        musicbanksize + (commonInFixedBank ? commonSize : 0));
    if (!flatTrackData)
    {
        driver = loadDriver(false);
        commonInFixedBank = commonFits(driver);
    }
    const int bankCapacity = musicbanksize + (commonInFixedBank ? commonSize : 0);

    if (commonInFixedBank)
    {
        const int commonAddr = musicbankaddr - commonSize;
        const int commonPos = commonAddr - fixeddrvaddr;
        std::copy(seqdata.begin(), seqdata.begin() + commonSize, driver.image.begin() + commonPos);
        for (int i = 0; i < musicnum; i++)
        {
            // 各曲バンクの先頭（$A000）にその曲のヘッダがある
            driver.image[commonPos + i * 2] = commonSize & 0xff;
            driver.image[commonPos + i * 2 + 1] = (commonSize >> 8) & 0xff;
        }
        const int pointerPos = driver.bgmPointer - fixeddrvaddr;
        driver.image[pointerPos] = commonAddr & 0xff;
        driver.image[pointerPos + 1] = (commonAddr >> 8) & 0xff;
    }

    nsfhead[0x0a] = driver.image[7];   // Init address
    nsfhead[0x0b] = driver.image[8];
    nsfhead[0x0c] = driver.image[9];   // Play address
    nsfhead[0x0d] = driver.image[10];

    for (int i = 0; i < 8; i++)
    {
        nsfhead[0x70 + i] = i;
    }

    std::ofstream ofs;
    ofs.open(outputPath, std::ofstream::out | std::ofstream::binary);
    if (!ofs)
    {
        std::cerr << "Faild to write file." << std::endl;
        exit(1);
    }

    for (int i = 0; i < 31; i++)
    {
        if (i < (int)title.length())
        {
            nsfhead[i + 0x0e] = title[i];
        }
        else
        {
            break;
        }
    }

    for (int i = 0; i < 31; i++)
    {
        if (i < (int)artist.length())
        {
            nsfhead[i + 0x2e] = artist[i];
        }
        else
        {
            break;
        }
    }

    for (int i = 0; i < 31; i++)
    {
        if (i < (int)copyright.length())
        {
            nsfhead[i + 0x4e] = copyright[i];
        }
        else
        {
            break;
        }
    }

    for (const auto& h : nsfhead)
    {
        if (ofs)
        {
            ofs.write(&h, sizeof(char));
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    ofs.write(reinterpret_cast<const char*>(driver.image.data()), driver.image.size());
    if (!ofs)
    {
        std::cerr << "Faild to write file." << std::endl;
        exit(1);
    }

    auto readWord = [](const std::vector<unsigned char>& data, int pos)
    {
        return static_cast<int>(data[pos]) | (static_cast<int>(data[pos + 1]) << 8);
    };

    auto writeWord = [](std::vector<unsigned char>& data, int pos, int value)
    {
        data[pos] = value & 0xff;
        data[pos + 1] = (value >> 8) & 0xff;
    };

    if (musicnum < 1 || seqdata.size() < static_cast<size_t>(musicnum * 2))
    {
        std::cerr << "Invalid sequence data." << std::endl;
        exit(1);
    }

    std::vector<int> musicaddr;
    for (int i = 0; i < musicnum; i++)
    {
        musicaddr.push_back(readWord(seqdata, i * 2));
    }

    int commonend = static_cast<int>(seqdata.size());
    for (const auto& addr : musicaddr)
    {
        if (addr < commonend)
        {
            commonend = addr;
        }
    }

    if (commonend < musicnum * 2 || commonend > static_cast<int>(seqdata.size()))
    {
        std::cerr << "Invalid sequence address." << std::endl;
        exit(1);
    }

    struct MusicBanks
    {
        std::vector<unsigned char> first;
        std::vector<std::vector<unsigned char>> additional;
    };

    int nextAdditionalBank = 2 + musicnum * 2;

    auto makeMusicBanks = [&](int music) -> MusicBanks
    {
        int oldstart = musicaddr[music];
        int oldend = static_cast<int>(seqdata.size());
        for (const auto& addr : musicaddr)
        {
            if (addr > oldstart && addr < oldend)
            {
                oldend = addr;
            }
        }

        if (oldstart < commonend || oldend > static_cast<int>(seqdata.size()))
        {
            std::cerr << "Invalid sequence address." << std::endl;
            exit(1);
        }

        int pos = oldstart;
        std::vector<int> trackaddr;
        while (pos < oldend && seqdata[pos] != 0xff)
        {
            if (pos + 3 >= oldend)
            {
                std::cerr << "Invalid track header." << std::endl;
                exit(1);
            }
            trackaddr.push_back(readWord(seqdata, pos + 2));
            pos += 4;
        }

        if (trackaddr.empty() || pos >= oldend)
        {
            std::cerr << "Invalid track header." << std::endl;
            exit(1);
        }

        int oldTrackDataStart = *std::min_element(trackaddr.begin(), trackaddr.end());
        if (oldTrackDataStart <= pos || oldTrackDataStart > oldend)
        {
            std::cerr << "Invalid track address." << std::endl;
            exit(1);
        }

        std::vector<int> trackbank;
        trackbank.push_back(2 + music * 2);
        for (size_t i = 1; i < trackaddr.size(); i++)
        {
            trackbank.push_back(nextAdditionalBank);
            nextAdditionalBank += 2;
        }

        const int newstart = commonend;
        const int newTrackDataStart = newstart + (oldTrackDataStart - oldstart) + static_cast<int>(trackaddr.size());
        MusicBanks result;

        for (size_t track = 0; track < trackaddr.size(); track++)
        {
            int trackend = oldend;
            for (const auto& addr : trackaddr)
            {
                if (addr > trackaddr[track] && addr < trackend)
                {
                    trackend = addr;
                }
            }

            std::vector<unsigned char> bank(seqdata.begin(), seqdata.begin() + commonend);
            for (int i = 0; i < musicnum; i++)
            {
                writeWord(bank, i * 2, newstart);
            }

            int headerpos = oldstart;
            while (seqdata[headerpos] != 0xff)
            {
                bank.push_back(seqdata[headerpos]);
                bank.push_back(seqdata[headerpos + 1]);
                bank.push_back(newTrackDataStart & 0xff);
                bank.push_back((newTrackDataStart >> 8) & 0xff);
                bank.push_back(trackbank[(headerpos - oldstart) / 4]);
                headerpos += 4;
            }
            bank.insert(bank.end(), seqdata.begin() + headerpos, seqdata.begin() + oldTrackDataStart);
            bank.insert(bank.end(), seqdata.begin() + trackaddr[track], seqdata.begin() + trackend);

            if (bank.size() > static_cast<size_t>(bankCapacity))
            {
                // 共通データを固定バンクに置く場合、曲バンクには共通データ以降だけが入る
                const int sharedSize = commonInFixedBank ? commonend : 0;
                std::cerr << "Sequence data size has reached maximum for a track." << std::endl;
                std::cerr << "Track data : " << bank.size() - sharedSize << " bytes, Max : " << musicbanksize << " bytes" << std::endl;
                exit(1);
            }

            bank.resize(bankCapacity, 0);
            if (track == 0)
            {
                result.first = std::move(bank);
            }
            else
            {
                result.additional.push_back(std::move(bank));
            }
        }
        return result;
    };

    std::vector<MusicBanks> musicbanks;
    if (flatTrackData)
    {
        for (auto& bank : makeFlatTrackBanks(seqdata, musicnum, bankCapacity))
        {
            musicbanks.push_back({ std::move(bank), {} });
        }
    }
    else
    {
        for (int i = 0; i < musicnum; i++)
        {
            musicbanks.push_back(makeMusicBanks(i));
        }
    }

    if (commonInFixedBank)
    {
        // 共通データは固定バンクにあるので、曲バンクからは取り除いて$A000から曲データを置く
        auto dropCommon = [&](std::vector<unsigned char>& bank)
        {
            bank.erase(bank.begin(), bank.begin() + commonend);
        };
        for (auto& banks : musicbanks)
        {
            dropCommon(banks.first);
            for (auto& bank : banks.additional)
            {
                dropCommon(bank);
            }
        }
    }

    int dpcmbank = nextAdditionalBank;
    if (dpcmbank + 3 > 0xff)
    {
        std::cerr << "NSF bank count has reached maximum." << std::endl;
        exit(1);
    }
    nsfhead[0x74] = dpcmbank;
    nsfhead[0x75] = dpcmbank + 1;
    nsfhead[0x76] = dpcmbank + 2;
    nsfhead[0x77] = dpcmbank + 3;

    auto musicDataPos = ofs.tellp();
    ofs.seekp(0x74, std::ios::beg);
    ofs.write(&nsfhead[0x74], 4);
    ofs.seekp(musicDataPos, std::ios::beg);
    if (!ofs)
    {
        std::cerr << "Faild to update NSF bank header." << std::endl;
        exit(1);
    }

    auto writeBank = [&](const std::vector<unsigned char>& bank)
    {
        for (const auto& s : bank)
        {
            if (ofs)
            {
                ofs.write(reinterpret_cast<const char*>(&s), sizeof(char));
            }
            else
            {
                std::cerr << "Faild to write file." << std::endl;
                exit(1);
            }
        }
    };

    for (const auto& banks : musicbanks)
    {
        writeBank(banks.first);
    }
    for (const auto& banks : musicbanks)
    {
        for (const auto& bank : banks.additional)
        {
            writeBank(bank);
        }
    }

    std::ifstream ifsd;
    int dpcmsize = 0;

    for (const auto& [n, file] : dpcmlist)
    {
        dpcmsize += file.size;
    }

    if (dpcmsize + dpcmoffset > dpcmbanksize)
    {
        std::cerr << "DPCM data size has reached maximum." << std::endl;
        std::cerr << "DPCM data : " << dpcmsize << " bytes, Max : " << dpcmbanksize - dpcmoffset << " bytes" << std::endl;
        exit(1);
    }

    for (int i = 0; i < dpcmoffset; i++)
    {
        if (ofs)
        {
            c = 0;
            ofs.write(&c, sizeof(char));
        }
        else
        {
            std::cerr << "Faild to write file." << std::endl;
            exit(1);
        }
    }

    for (const auto& [n, file] : dpcmlist)
    {
        ifsd.open(std::filesystem::path(file.path), std::ifstream::binary);

        for (int i = 0; i < file.size; i++)
        {
            if (ifsd && ofs)
            {
                ifsd.read(&c, sizeof(char));
                ofs.write(&c, sizeof(char));
            }
            else
            {
                std::cerr << "Faild to write file." << std::endl;
                exit(1);
            }
        }

        ifsd.close();
    }

    ofs.close();
}
