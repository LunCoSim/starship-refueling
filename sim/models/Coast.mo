model Coast
  "From the end of the burn to the Moon without engines: an ellipse whose far end is at the Moon's distance"
  // Only the Earth pulls, as in Departure.mo; near the Moon the real path bends towards it.
  parameter Real pace = 1 "Seconds of the flight in each second of the simulation";
  parameter Real mu = 3.986004418e14;
  parameter Real near_m = 6778137 "Distance from the middle of the Earth where the ellipse begins";
  parameter Real far_m = 384400000 "The Moon's distance on the day of arrival";
  parameter Real stop_m = 6000000 "How far before the Moon's middle the picture ends";
  output Real clock_s(start = 0, fixed = true);
  output Real day;
  output Real ship_rad(start = 0, fixed = true) "Angle from the start of the ellipse";
  output Real ship_m, earth_km "Distance from the middle of the Earth";
  output Real ship_kmh;
  output Real tail_rad = 0;
  output Real done;
protected
  Real a, e, p;
equation
  a = 0.5*(near_m + far_m);
  e = (far_m - near_m)/(far_m + near_m);
  p = a*(1 - e^2);
  done = if ship_m >= far_m - stop_m then 1 else 0;
  der(clock_s) = if done > 0.5 then 0 else pace;
  der(ship_rad) = if done > 0.5 then 0 else pace*sqrt(mu*p)/ship_m^2;
  ship_m = p/(1 + e*cos(ship_rad));
  day = clock_s/86400;
  earth_km = ship_m/1000;
  ship_kmh = 3.6*sqrt(mu*(2/ship_m - 1/a));
end Coast;
