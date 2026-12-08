// rename.cpp —— 命令行批量重命名工具 (C++17, MinGW/MSYS2)
// 编译: g++ -std=c++17 -O2 -static rename.cpp -o rename.exe
#include <filesystem>
#include <iostream>
#include <string>
#include <vector>
#include <regex>
#include <algorithm>
#include <iomanip>
#include <sstream>
#include <cstdlib>

namespace fs = std::filesystem;

struct Options {
    fs::path dir = ".";
    std::string prefix, suffix;
    std::string replaceOld, replaceNew;
    bool doNumber = false;
    int start = 1;
    int pad = 0;               // 0 = 自动最小位数
    bool dryRun = false;
    std::string filter = "*";
};

static void usage(const char* prog) {
    std::cout <<
        "用法: " << prog << " [选项]\n"
        "  --dir <路径>        要处理的目录 (默认当前目录)\n"
        "  --prefix <串>       文件名前加前缀 (不含扩展名)\n"
        "  --suffix <串>       扩展名前加后缀\n"
        "  --replace <旧> <新> 替换文件名(不含扩展名)中的子串\n"
        "  --number            按顺序编号重命名 (01.jpg, 02.jpg...)\n"
        "  --start <n>         编号起始值 (默认 1)\n"
        "  --pad <n>           编号位数 (默认自动)\n"
        "  --filter <glob>     只处理匹配的文件, 如 *.jpg (默认全部)\n"
        "  --dry-run           只预览不执行\n"
        "  -h, --help          帮助\n";
}

// 把 glob 转成正则 (转义正则特殊字符)
static std::regex globToRegex(const std::string& pat) {
    std::string re;
    for (char c : pat) {
        if (c == '*') re += ".*";
        else if (c == '?') re += '.';
        else if (std::string("\\^$.|+()[]{}").find(c) != std::string::npos) {
            re += '\\'; re += c;
        } else re += c;
    }
    return std::regex(re, std::regex::icase);
}

static std::string padNumber(int n, int pad) {
    std::ostringstream os;
    if (pad > 0) os << std::setw(pad) << std::setfill('0');
    os << n;
    return os.str();
}

int main(int argc, char* argv[]) {
    Options opt;
    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        auto next = [&]() -> std::string {
            if (i + 1 >= argc) { std::cerr << "缺少参数: " << a << "\n"; std::exit(1); }
            return argv[++i];
        };
        if (a == "-h" || a == "--help")        { usage(argv[0]); return 0; }
        else if (a == "--dir")                 opt.dir = next();
        else if (a == "--prefix")              opt.prefix = next();
        else if (a == "--suffix")              opt.suffix = next();
        else if (a == "--replace")             { opt.replaceOld = next(); opt.replaceNew = next(); }
        else if (a == "--number")              opt.doNumber = true;
        else if (a == "--start")               opt.start = std::stoi(next());
        else if (a == "--pad")                 opt.pad = std::stoi(next());
        else if (a == "--filter")              opt.filter = next();
        else if (a == "--dry-run")             opt.dryRun = true;
        else { std::cerr << "未知选项: " << a << "\n"; usage(argv[0]); return 2; }
    }

    if (!fs::exists(opt.dir) || !fs::is_directory(opt.dir)) {
        std::cerr << "目录不存在: " << opt.dir << "\n";
        return 1;
    }

    std::regex filterRe = globToRegex(opt.filter);
    std::vector<fs::path> files;
    for (auto& e : fs::directory_iterator(opt.dir)) {
        if (!e.is_regular_file()) continue;
        std::string name = e.path().filename().string();
        if (!std::regex_match(name, filterRe)) continue;
        files.push_back(e.path());
    }
    std::sort(files.begin(), files.end());

    int changes = 0, conflicts = 0, errors = 0, num = opt.start;
    for (auto& p : files) {
        fs::path parent = p.parent_path();
        std::string fname = p.filename().string();
        std::string stem = p.stem().string();
        std::string ext = p.extension().string();

        std::string newStem = stem;
        if (opt.doNumber) {
            newStem = padNumber(num++, opt.pad);   // 编号模式: 忽略前缀/后缀
        } else {
            newStem = opt.prefix + newStem + opt.suffix;
            if (!opt.replaceOld.empty()) {          // 全量替换子串
                std::string out, s = newStem, sub = opt.replaceOld, r = opt.replaceNew;
                size_t pos = 0;
                while (true) {
                    size_t found = s.find(sub, pos);
                    if (found == std::string::npos) { out += s.substr(pos); break; }
                    out += s.substr(pos, found - pos) + r;
                    pos = found + sub.size();
                }
                newStem = out;
            }
        }
        if (newStem == stem) continue;             // 没变化跳过

        fs::path newPath = parent / (newStem + ext);
        std::cout << (opt.dryRun ? "[预览] " : "[执行] ")
                  << fname << "  ->  " << newPath.filename().string() << "\n";

        if (fs::exists(newPath)) {
            std::cerr << "  !! 冲突, 跳过: 目标已存在 " << newPath.filename().string() << "\n";
            ++conflicts;
            continue;
        }
        if (opt.dryRun) { ++changes; continue; }
        try {
            fs::rename(p, newPath);
            ++changes;
        } catch (const fs::filesystem_error& e) {
            std::cerr << "  !! 重命名失败: " << e.what() << "\n";
            ++errors;
        }
    }
    std::cout << "\n完成: 改名 " << changes << " 个, 冲突 " << conflicts
              << " 个, 失败 " << errors << " 个\n";
    return errors ? 1 : 0;
}