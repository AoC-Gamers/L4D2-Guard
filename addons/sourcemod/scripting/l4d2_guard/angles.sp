void l4d2_guard_angles_patch(float angles[3])
{
	static const float maxPitch = 89.01;
	if (angles[0] > maxPitch)
		angles[0] = maxPitch;
	else if (angles[0] < -maxPitch)
		angles[0] = -maxPitch;

	angles[2] = 0.0;
}
