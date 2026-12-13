// Call only for a validated player while sampling the target, never from a delayed audit.
L4D2ZombieClassType aim_infected_class(int target)
{
	if (L4D_GetClientTeam(target) != L4DTeam_Infected)
		return L4D2ZombieClass_None;
	return L4D2_GetPlayerZombieClass(target);
}

// The bundled Left 4 DHooks name table starts at index 0, the class enum at 1.
// Only playable infected classes belong to these two player-target detectors.
void aim_class_name(L4D2ZombieClassType infectedClass, char[] name, int length)
{
	switch (infectedClass) {
		case L4D2ZombieClass_Smoker: strcopy(name, length, "smoker");
		case L4D2ZombieClass_Boomer: strcopy(name, length, "boomer");
		case L4D2ZombieClass_Hunter: strcopy(name, length, "hunter");
		case L4D2ZombieClass_Spitter: strcopy(name, length, "spitter");
		case L4D2ZombieClass_Jockey: strcopy(name, length, "jockey");
		case L4D2ZombieClass_Charger: strcopy(name, length, "charger");
		case L4D2ZombieClass_Tank: strcopy(name, length, "tank");
		default: name[0] = 0;
	}
}

void aim_append_classes(KeyValues record, L4D2ZombieClassType infectedClass,
		L4D2ZombieClassType firstInfectedClass = L4D2ZombieClass_None)
{
	char name[L4D2_GUARD_CLASS_LENGTH];
	aim_class_name(firstInfectedClass, name, sizeof(name));
	if (name[0]) {
		if (record != null)
			record.SetString("first_infected_class", name);
		Format(line_buffer, sizeof(line_buffer), "%s FirstInfectedClass=%s", line_buffer, name);
	}
	aim_class_name(infectedClass, name, sizeof(name));
	if (name[0]) {
		if (record != null)
			record.SetString("infected_class", name);
		Format(line_buffer, sizeof(line_buffer), "%s InfectedClass=%s", line_buffer, name);
	}
}
