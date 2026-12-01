// Third Life rink core, LAB (lane K8 "balance"): see lab_rules.h. Measurement only. The file's parse is the game's (RinkGlue::LoadRules).
#include "lab_rules.h"

#include "rink_rules.h"
#include "DifficultyProfile.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"

#include <cstdio>
#include <cstdlib>
#include <cstring>

namespace Lab
{
	namespace
	{
		std::string SetOne(UJamCartridge& Cart, const std::string& Key, double Value, FRulesFile& Out)
		{
#if defined(RINK_THIRDLIFE)
			if (!TlSetRule(Cart.Game.Tl, Key.c_str(), Value)) return "unknown rule \"" + Key + "\" (not a switch of native/patches-thirdlife)";
			char B[96];
			std::snprintf(B, sizeof(B), "%s%s=%g", Out.Applied.empty() ? "" : ",", Key.c_str(), Value);
			Out.Applied += B;
			return "";
#else
			(void)Cart; (void)Value; (void)Out;
			return "rule \"" + Key + "\" needs the thirdlife runner (rinklab-thirdlife.exe: rink.sh lab-build-thirdlife)";
#endif
		}
	}

	std::string LoadRules(UJamCartridge& Cart, const std::string& CartridgeName, const std::string& Overrides, FRulesFile& Out)
	{
		Out = FRulesFile();
		FString Path = UJamCartridge::ResolveCartridgePath(FString(CartridgeName.c_str()));
		const FString Suffix(TEXT(".cartridge.json"));
		if (Path.EndsWith(Suffix)) Path = Path.LeftChop(Suffix.Len()) + TEXT(".rules.json");
		else Path = Path + TEXT(".rules.json");
		FString Text;
		if (FPaths::FileExists(Path) && FFileHelper::LoadFileToString(Text, *Path))
		{
			// the game's reader (native/glue/rink_rules.cpp, RinkCore.load_rules): one parse of tl.rink.rules/1, so a file the game refuses
			// (no schema, an unknown key, a switch this tree has not) is refused here in the same words
			Out.bFound = true;
			RinkGlue::FRules File;
			const std::string E = RinkGlue::LoadRules(Cart, Text, File);
			if (!E.empty()) return E;
			for (int I = 0; I < 3; ++I) Out.LevelTune[I] = File.LevelTune[I];
			Out.Applied = File.Applied;
		}
		// -tl=key=value,key=value
		size_t At = 0;
		while (At < Overrides.size())
		{
			size_t Comma = Overrides.find(',', At);
			if (Comma == std::string::npos) Comma = Overrides.size();
			const std::string Pair = Overrides.substr(At, Comma - At);
			At = Comma + 1;
			if (Pair.empty()) continue;
			const size_t Eq = Pair.find('=');
			if (Eq == std::string::npos) return "bad -tl pair \"" + Pair + "\" (key=value)";
			const std::string E = SetOne(Cart, Pair.substr(0, Eq), std::atof(Pair.substr(Eq + 1).c_str()), Out);
			if (!E.empty()) return E;
		}
		return "";
	}

	std::string ApplyLevelTune(const FRulesFile& R, const char* Level, const std::string& Extra, JamAI::FJamAIParams& P)
	{
		const std::string L(Level ? Level : "");
		const int At = L == "rookie" ? 0 : L == "all_star" ? 2 : 1;
		std::string Tune = R.LevelTune[At];
		if (!Extra.empty()) Tune += (Tune.empty() ? "" : ";") + Extra;
		if (Tune.empty()) return "";
		char Err[256] = {};
		if (!JamAI::ApplyDifficultyTune(Tune.c_str(), P, Err, sizeof(Err))) return std::string("level tune: ") + Err;
		return "";
	}
}
