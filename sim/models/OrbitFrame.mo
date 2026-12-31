model OrbitFrame
  "The frame that travels with the depot: y up from the Earth, x along the flight, z = x cross y"
  // Orbit positions come in axes that do not turn, z to the pole. LunCoSim draws what flies round the Earth in axes that
  // turn with it: x at Greenwich on the equator, y at the pole.
  parameter Real delta_t_s = 69.184 "Celestial time less universal time (s)";
  input Real celestial_time_s = 0;
  input Real position_x = 6778137;
  input Real position_y = 0;
  input Real position_z = 0;
  input Real velocity_x = 0;
  input Real velocity_y = 7669;
  input Real velocity_z = 0;
  output Real up_x, up_y, up_z;
  output Real along_x, along_y, along_z;
  output Real height_km, speed_kmh;
  output Real orbit_rate "Turn rate of the frame (rad/s)";
protected
  Real gmst, c, s, r, v, vr, fx, fy, fz, f;
equation
  gmst = (280.46061837 + 360.98564736629*(celestial_time_s - delta_t_s)/86400)*0.017453292519943295;
  c = cos(gmst);
  s = sin(gmst);
  r = max(1, sqrt(position_x^2 + position_y^2 + position_z^2));
  v = sqrt(velocity_x^2 + velocity_y^2 + velocity_z^2);
  up_x = (position_x*c + position_y*s)/r;
  up_y = position_z/r;
  up_z = (position_x*s - position_y*c)/r;
  // The part of the velocity that is level.
  vr = (position_x*velocity_x + position_y*velocity_y + position_z*velocity_z)/r;
  fx = velocity_x - vr*position_x/r;
  fy = velocity_y - vr*position_y/r;
  fz = velocity_z - vr*position_z/r;
  f = max(1e-6, sqrt(fx^2 + fy^2 + fz^2));
  along_x = (fx*c + fy*s)/f;
  along_y = fz/f;
  along_z = (fx*s - fy*c)/f;
  height_km = (r - 6378137)/1000;
  speed_kmh = 3.6*v;
  orbit_rate = f/r;
end OrbitFrame;
