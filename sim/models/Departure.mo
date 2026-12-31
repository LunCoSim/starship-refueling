model Departure
  "The full ship leaves a 400 km orbit for the Moon: gravity of the Earth, thrust along the flight, mass that burns away"
  parameter Real pace = 1 "Seconds of the burn in each second of the simulation";
  parameter Real start_s = 6 "Engines light, on the clock of the burn";
  parameter Real mu(unit = "m3/s2") = 3.986004418e14;
  parameter Real orbit_radius_m = 6778137;
  parameter Real start_kg = 1501000 "Ship with cargo and the propellant that Campaign.mo asks for";
  parameter Real engines = 3 "Vacuum engines";
  parameter Real engine_n = 2697000;
  parameter Real isp_s = 380;
  parameter Real apogee_goal_m = 384400000 "Mean distance of the Moon";
  parameter Real rise_s = 1.5 "Engines come up to full thrust";
  // The plane of the orbit
  parameter Real inclination_deg = 30.5;
  parameter Real node_deg = 40;
  parameter Real place_deg = 200 "From the node to the place where the scene begins";
  input Real celestial_time_s = 851126400 "Seconds since J2000; read at the start";
  output Real orbit_time_s;
  output Real position_x, position_y, position_z "Axes that do not turn, z to the pole";
  output Real velocity_x, velocity_y, velocity_z;
  output Real light_lm "Light of the exhaust on the hull, by eye";
  output Real x(start = 0, fixed = true, nominal = 1e7) "Place in the plane of the orbit (m)";
  output Real y(start = orbit_radius_m, fixed = true, nominal = 1e7);
  output Real vx(start = sqrt(mu/orbit_radius_m), fixed = true, nominal = 1e4);
  output Real vy(start = 0, fixed = true, nominal = 1e4);
  output Real burnt_kg(start = 0, fixed = true, nominal = 1e5);
  output Real level(start = 0, fixed = true) "Thrust against full thrust";
  output Real mass_kg, propellant_t, thrust_n, acceleration_mps2;
  output Real height_km, speed_kmh, speed_mps, gained_mps, dv_mps(start = 0, fixed = true);
  output Real apogee_km;
  output Real burn_s(start = 0, fixed = true);
  discrete output Real cut(start = 0, fixed = true) "1 once the orbit reaches the Moon";
protected
  Real r, v, energy, momentum, want, ecc;
  parameter Real deg = 0.017453292519943295;
  parameter Real ci = cos(inclination_deg*deg), si = sin(inclination_deg*deg), cn = cos(node_deg*deg), sn = sin(node_deg*deg);
  parameter Real cp = cos(place_deg*deg), sp = sin(place_deg*deg);
  Real start_clock(nominal = 1e9);
  Real a, b, da, db "Along the node and across it, in the plane";
initial equation
  start_clock = celestial_time_s;
equation
  r = sqrt(x^2 + y^2);
  v = sqrt(vx^2 + vy^2);
  mass_kg = start_kg - burnt_kg;
  want = if pace*time >= start_s and cut < 0.5 then 1 else 0;
  der(level) = pace*((want - level)/(rise_s/3));
  thrust_n = engines*engine_n*level;
  acceleration_mps2 = thrust_n/mass_kg;
  der(burnt_kg) = pace*(thrust_n/(isp_s*9.80665));
  der(dv_mps) = pace*(acceleration_mps2);
  der(burn_s) = pace*(want);
  der(x) = pace*(vx);
  der(y) = pace*(vy);
  der(vx) = pace*(-mu*x/r^3 + acceleration_mps2*vx/v);
  der(vy) = pace*(-mu*y/r^3 + acceleration_mps2*vy/v);
  energy = v^2/2 - mu/r;
  momentum = x*vy - y*vx;
  ecc = sqrt(max(0, 1 + 2*energy*momentum^2/mu^2));
  apogee_km = if energy < -1000 then (-mu/(2*energy)*(1 + ecc))/1000 else 1e9;
  when apogee_km*1000 >= apogee_goal_m then
    cut = 1;
  end when;
  der(start_clock) = 0;
  orbit_time_s = start_clock + pace*time;
  // y starts away from the Earth at the place, x along the flight.
  a = cp*y - sp*x;
  b = sp*y + cp*x;
  da = cp*vy - sp*vx;
  db = sp*vy + cp*vx;
  position_x = cn*a - sn*ci*b;
  position_y = sn*a + cn*ci*b;
  position_z = si*b;
  velocity_x = cn*da - sn*ci*db;
  velocity_y = sn*da + cn*ci*db;
  velocity_z = si*db;
  light_lm = 6e8*level;
  height_km = (r - 6378137)/1000;
  speed_mps = v;
  speed_kmh = 3.6*v;
  gained_mps = v - sqrt(mu/orbit_radius_m);
  propellant_t = (mass_kg - 125000)/1000;
end Departure;
