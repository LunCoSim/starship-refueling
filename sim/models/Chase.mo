model Chase
  "A tanker catches up with the depot: up to a low orbit, round the Earth faster than the depot, and on half an ellipse to its height"
  // Both fly in one plane. Angles count along the flight from the launch site, as it stands at liftoff.
  parameter Real pace = 1 "Seconds of the flight in each second of the simulation";
  parameter Real earth_m = 6378137;
  parameter Real mu = 3.986004418e14;
  parameter Real depot_height_m = 400000;
  parameter Real park_height_m = 250000 "Of the waiting orbit";
  parameter Real climb_s = 520 "Liftoff to engine cutoff";
  parameter Real climb_rad = 0.235 "Way over the ground meanwhile, 1500 km";
  parameter Real wait_s = 8000 "In the waiting orbit; the launch is timed to it";
  output Real clock_s(start = 0, fixed = true);
  output Real tanker_rad "Where the tanker is";
  output Real tanker_m "Its distance from the middle of the Earth";
  output Real tanker_height_km, tanker_kmh;
  output Real depot_rad;
  output Real behind_km "The tanker's way to the depot, along the orbit";
  output Real tail_rad "Where the drawn trail begins";
  output Real depot_tail_rad;
  output Real arrive_s "Liftoff to the depot";
  output Real leave_rad "Where the waiting orbit is left";
  output Real burn_mps "Both engine burns between the orbits";
  output Real done;
protected
  constant Real pi = 3.141592653589793;
  Real r1, r2, a, e, n1, n2, half_s, leave_s, u, lift, turn;
  Real anomaly(start = 0, fixed = true) "On the ellipse, from its lowest point";
equation
  der(clock_s) = pace;
  r1 = earth_m + park_height_m;
  r2 = earth_m + depot_height_m;
  a = 0.5*(r1 + r2);
  e = (r2 - r1)/(r2 + r1);
  n1 = sqrt(mu/r1^3);
  n2 = sqrt(mu/r2^3);
  half_s = pi*sqrt(a^3/mu);
  leave_s = climb_s + wait_s;
  arrive_s = leave_s + half_s;
  leave_rad = climb_rad + n1*wait_s;
  done = if clock_s >= arrive_s then 1 else 0;
  // The climb is a smooth curve that ends level at the speed of the orbit; Starship's flight itself is in the Starship twin.
  u = max(0, min(1, clock_s/climb_s));
  lift = 1 - (1 - u)^2.2;
  turn = climb_rad*u^2*(1 + (n1*climb_s/climb_rad - 2)*(u - 1));
  der(anomaly) = if clock_s >= leave_s and anomaly < pi then pace*sqrt(mu*a*(1 - e^2))/(a*(1 - e^2)/(1 + e*cos(anomaly)))^2 else 0;
  tanker_m = if clock_s < climb_s then earth_m + park_height_m*lift elseif clock_s < leave_s then r1 else a*(1 - e^2)/(1 + e*cos(anomaly));
  depot_rad = leave_rad + pi + n2*(clock_s - arrive_s);
  tanker_rad = if clock_s < climb_s then turn elseif clock_s < leave_s then climb_rad + n1*(clock_s - climb_s) elseif done < 0.5 then leave_rad + min(pi, anomaly) else depot_rad;
  tanker_height_km = (tanker_m - earth_m)/1000;
  tanker_kmh = 3.6*(if clock_s < climb_s then n1*r1*u else sqrt(mu*(2/tanker_m - (if clock_s < leave_s then 1/r1 else 1/a))));
  behind_km = (depot_rad - tanker_rad)*r2/1000;
  tail_rad = tanker_rad - 2.6;
  depot_tail_rad = depot_rad - 1.2;
  burn_mps = sqrt(mu/r1)*(sqrt(r2/a) - 1) + sqrt(mu/r2)*(1 - sqrt(r1/a));
end Chase;
