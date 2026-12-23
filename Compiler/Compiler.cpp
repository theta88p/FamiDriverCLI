#include <climits>
#include <iostream>
#include <filesystem>
#include "MMLReader.h"
#include "FileWriter.h"

void outputUsage()
{
    std::cout << "famidrvc Input -Options\n\n";
    std::cout << "  -o\tOutput filename\n";
    std::cout << "  -n\tOutput nes file\n";
    std::cout << "  -r\tOutput raw data\n";
    std::cout << "  --start [<music>:]<bar>\tPlay from a bar (ignores ! in the MML)\n";
}

// --start [<music>:]<bar>
StartOption parseStartOption(const std::wstring& text)
{
    auto number = [](const std::wstring& digits, int low, int high)
    {
        if (digits.empty() || digits.size() > 10 || !std::all_of(digits.begin(), digits.end(), iswdigit))
        {
            std::wcerr << "--start expects [<music>:]<bar>, for example 17 or 2:17." << std::endl;
            exit(1);
        }
        const long long value = std::stoll(digits);
        if (value < low || value > high)
        {
            std::wcerr << "--start value must be " << std::to_wstring(low) << " to " << std::to_wstring(high) << "." << std::endl;
            exit(1);
        }
        return static_cast<int>(value);
    };
    StartOption start;
    const auto colon = text.find(L':');
    if (colon != std::wstring::npos)
    {
        start.hasMusic = true;
        start.music = number(text.substr(0, colon), 0, INT_MAX);
    }
    start.bar = number(colon == std::wstring::npos ? text : text.substr(colon + 1), 1, 1000000);
    return start;
}

int wmain(int argc, wchar_t* argv[])
{
    std::wstring input;
    std::wstring output;
    std::wstring dir;
    std::wstring ext;
    bool raw = false;
    bool nes = false;
    StartOption start;

    WCHAR             fileName[MAX_PATH + 1];
    VS_FIXEDFILEINFO* pFileInfo = nullptr;
    UINT              queryLen = 0;
    std::wstring      fileVersion;

    ::GetModuleFileName(NULL, fileName, MAX_PATH);

    DWORD size = ::GetFileVersionInfoSize(fileName, NULL);
    std::vector<BYTE> version(size);
    if (size != 0 &&
        ::GetFileVersionInfo(fileName, NULL, size, version.data()) &&
        ::VerQueryValue(version.data(), L"\\", (void**)&pFileInfo, &queryLen) &&
        pFileInfo != nullptr && queryLen >= sizeof(VS_FIXEDFILEINFO))
    {
        fileVersion = std::format(L"{0}.{1}.{2}",
            HIWORD(pFileInfo->dwFileVersionMS),
            LOWORD(pFileInfo->dwFileVersionMS),
            HIWORD(pFileInfo->dwFileVersionLS));
    }

    std::wcout.imbue(std::locale("Japanese"));
    std::wcout << "FamiDriverCLI MML Compiler v" << fileVersion << " (c)theta 2024 - 2026" << std::endl;
    std::wcout << std::endl;

    if (argc < 2)
    {
        outputUsage();
        exit(1);
    }

    // 入力ファイルのフォルダへ移動する前の、起動時のフォルダを-oの相対パスの基準にする
    const std::filesystem::path launchDir = std::filesystem::current_path();

    if (argv[1][0] == L'\0')
    {
        std::wcerr << "Enter filename." << std::endl;
        exit(1);
    }
    else
    {
        bool res = false;
        input = argv[1];
        if (Utils::GetFullPath(input))
        {
            if (Utils::GetDir(input, dir))
            {
                if (SetCurrentDirectory(dir.c_str()))
                {
                    res = true;
                }
            }
        }

        if (!res)
        {
            std::wcerr << "Faild to set current directory." << std::endl;
            exit(1);
        }
    }

    for (int i = 2; i < argc; i++)
    {
        if (std::wstring(argv[i]) == L"--start")
        {
            if (i + 1 >= argc)
            {
                std::wcerr << "Missing bar after --start." << std::endl;
                exit(1);
            }
            if (start.bar > 0)
            {
                std::wcerr << "--start specified more than once." << std::endl;
                exit(1);
            }
            start = parseStartOption(argv[++i]);
        }
        else if (argv[i][0] == '-')
        {
            switch (argv[i][1])
            {
            case 'o':
            case 'O'://Output
                if (i + 1 >= argc || argv[i + 1][0] == L'\0' || argv[i + 1][0] == L'-')
                {
                    std::wcerr << "Missing output filename." << std::endl;
                    exit(1);
                }
                output = (launchDir / argv[++i]).lexically_normal().wstring();
                break;
            case 'r':
            case 'R'://Raw
                raw = true;
                break;
            case 'n':
            case 'N'://NES
                nes = true;
                break;
            default:
                std::wcerr << "Unknown option '-" << argv[i][1] << "'" << std::endl;
                exit(1);
            }
        }
    }

    std::wcout << "Input: " << input << std::endl;
    MMLReader reader(input);
    reader.startOption = start;
    try
    {
        reader.readMML();
    }
    catch (const std::exception& e)
    {
        std::cerr << "Error: " << e.what() << std::endl;
        exit(1);
    }
    if (reader.startMusic >= 0)
    {
        std::wcout << L"Start: Music" << std::to_wstring(reader.startMusic) << " from tick " << std::to_wstring(reader.startTick)
            << " (song index " << reader.startIndex << ")" << std::endl;
    }

    if (raw)
    {
        ext = L"bin";
    }
    else if (nes)
    {
        ext = (reader.expdevice & Expdev::FDS) ? L"fds" : L"nes";
    }
    else
    {
        ext = L"nsf";
    }

    if (output.empty())
    {
        std::filesystem::path outputPath(input);
        outputPath.replace_extension(ext);
        output = outputPath.wstring();
    }

    std::wcout << "Output: " << output << std::endl << std::endl;

    FileWriter writer(output, reader);

    if (raw)
    {
        writer.createBin();
    }
    else if (nes)
    {
        if (reader.expdevice & Expdev::FDS)
        {
            writer.createFds();
        }
        else
        {
            writer.createNes();
        }
    }
    else
    {
        writer.createNsf();
    }

    std::wcout << "Finished!" << std::endl;
    exit(0);
}
