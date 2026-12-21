void() Neo_initialize;
float() Neo_Glow; // STAL
.float fx_greenblue; // read by the engine by name - don't rename
void(entity p) Neo_GlowViewer; // STAL
void(entity targ, entity attacker) Neo_deathThink;
void() Neo_introducePlayer;
void(string mtext, string btext) Neo_ClassMenu; // STAL
void() Neo_calcNeoFactors;
void(entity attacker) Neo_assignNeo;
void(entity player) Neo_removeNeo;
void(entity player, float teamNumber) Neo_possessionsChangeTeam;
float(entity a, entity b) Neo_teammate;
void() Neo_invPrint;
void() Neo_centerPrint;
void() Neo_errorCheck;
