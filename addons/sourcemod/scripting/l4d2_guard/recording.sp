#undef REQUIRE_EXTENSIONS
#undef AUTOLOAD_EXTENSIONS
#include <sourcetvmanager>
#define AUTOLOAD_EXTENSIONS
#define REQUIRE_EXTENSIONS

int guard_recording_tick()
{
	if (g_Runtime.hasSourceTVManager && SourceTV_IsRecording())
		return SourceTV_GetRecordingTick();
	return -1;
}
