model Campaign
  "How many tankers it takes to fill one ship for the Moon: the rocket equation says how much, the tankers bring it, and some of it boils away"
  parameter Real days_per_s = 12 "Days of the campaign in each second of the simulation";
  // What the ship for the Moon needs
  parameter Real dry_kg = 120000 "Lunar Starship without propellant: assumed, as in the Lunar Starship twin";
  parameter Real cargo_kg = 5000 "Crew, suits and cargo";
  parameter Real dv_leave_mps = 3150 "Low Earth orbit to the way to the Moon";
  parameter Real dv_arrive_mps = 430 "Into the near-rectilinear halo orbit round the Moon";
  parameter Real dv_land_mps = 2750 "Down to the surface";
  parameter Real dv_return_mps = 2750 "and back up";
  parameter Real reserve = 0.02 "On the sum of the speed changes";
  parameter Real isp_s = 380 "Vacuum engines";
  parameter Real arrives_with_kg = 74800 "Left in the ship when it reaches orbit. The Starship twin has 126 t of ship, 40.9 t of payload and 32.892 t of propellant after insertion (coast.usda), 199.8 t in all; less this ship and its cargo, 125 t";
  // What the tankers bring
  parameter Real tanker_kg = 100000 "Each tanker's load in orbit";
  parameter Real transfer_loss_kg = 1000 "Lost in each transfer";
  parameter Real depot_start_kg = 74800 "In the depot when it reaches orbit: assumed as heavy as the lunar ship with its cargo";
  parameter Real boiloff_per_day = 0.001 "Share of the depot's propellant that boils away each day";
  parameter Real interval_days = 6 "Between two tankers: SpaceX's target, as NASA's inspector general reports it (IG-26-004, March 2026)";
  output Real dv_mps "Speed change that the mission asks for";
  output Real mission_kg "Propellant for the mission";
  output Real need_kg "To be in the depot when the ship docks";
  output Real need_t;
  output Real day(start = 0, fixed = true);
  discrete output Real flights(start = 0, fixed = true) "Tankers so far";
  discrete output Real ready(start = 0, fixed = true) "1 when the depot holds enough";
  discrete output Real ready_day(start = 0, fixed = true);
  output Real depot_kg(start = depot_start_kg, fixed = true);
  output Real depot_t, depot_percent "of what the ship needs";
  output Real boiled_kg(start = 0, fixed = true);
  output Real phase "Where the present tanker is in its visit, 0 to 1";
  output Real ship_x_m, ship_y_m, ship_z_m "Where the time-lapse shows the present tanker: choreography, not flight";
  output Real lox_kg, ch4_kg "In the depot's tanks";
  output Real lox_kgs, ch4_kgs "For the picture: the flow of Transfer.mo, 370 and 181 kg/s, spread over the whole visit";
  output Real level = if ready < 0.5 and phase > 0.34 and phase < 0.70 then 1 else 0 "For the picture: 1 while a tanker is docked";
  output Real launches "Tankers, the depot and the ship itself";
equation
  dv_mps = (1 + reserve)*(dv_leave_mps + dv_arrive_mps + dv_land_mps + dv_return_mps);
  mission_kg = (dry_kg + cargo_kg)*(exp(dv_mps/(isp_s*9.80665)) - 1);
  need_kg = mission_kg - arrives_with_kg + transfer_loss_kg;
  need_t = need_kg/1000;
  der(day) = days_per_s;
  der(boiled_kg) = days_per_s*boiloff_per_day*depot_kg;
  der(depot_kg) = -days_per_s*boiloff_per_day*depot_kg;
  when sample(interval_days/days_per_s, interval_days/days_per_s) then
    flights = if pre(ready) > 0.5 then pre(flights) else pre(flights) + 1;
    ready = if pre(ready) > 0.5 or pre(depot_kg) + tanker_kg - transfer_loss_kg >= need_kg then 1 else 0;
    ready_day = if pre(ready) < 0.5 and ready > 0.5 then day else pre(ready_day);
    reinit(depot_kg, if pre(ready) > 0.5 then pre(depot_kg) else pre(depot_kg) + tanker_kg - transfer_loss_kg);
  end when;
  depot_t = depot_kg/1000;
  depot_percent = 100*depot_kg/need_kg;
  phase = if ready > 0.5 then 0 else day/interval_days - flights;
  launches = flights + 2;
  lox_kg = depot_kg*3.6/4.6;
  ch4_kg = depot_kg/4.6;
  lox_kgs = if ready > 0.5 then 0 else 0.36*370;
  ch4_kgs = if ready > 0.5 then 0 else 0.36*181;
  // A tanker comes from behind, is docked for the middle of its interval, and drops away downwards.
  ship_x_m = if ready > 0.5 then -9.9 - 400 else if phase < 0.30 then -9.9 - 60*(1 - phase/0.30)^2 else -9.9 - (if phase > 0.72 then 60*((phase - 0.72)/0.28)^2 else 0);
  ship_y_m = if phase > 0.72 then -45*((phase - 0.72)/0.28)^2 else 0;
  ship_z_m = 0;
end Campaign;
