#pragma once
#include <vector>

struct SubData
{
	int num = 0;
	int exitLength = 0;		// 戻るときのl。0なら呼び出し元のまま
	bool raw = false;
	int driverTicks = -1; // -1 leaves the caller’s driver default unchanged
	bool usesCallerDefault = false;	// 呼び出し元のドライバのデフォルト音長で鳴る音符がある
	int addr = 0;
	int tone = 0; // 抜けたときの音色
	long long ticks = 0;			// 1回の呼び出しで鳴らすtick数
	long long idealNum = 0;			// 1回の呼び出しの理想の長さ（分子）
	long long idealDen = 1;			// 1回の呼び出しの理想の長さ（分母）
	std::vector<unsigned char>data;
};

