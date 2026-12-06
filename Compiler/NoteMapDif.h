#pragma once
#include "NoteMap.h"

using NoteMapTgt = int;

struct NoteMapDif
{
	int number = 0;
	std::map<NoteMapTgt, NoteMap> maplist;
};

bool operator<(const NoteMapDif& t1, const NoteMapDif& t2);