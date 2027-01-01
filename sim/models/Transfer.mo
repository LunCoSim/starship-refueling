model Transfer
  "Oxygen and methane flow from one docked ship to the other: a small push settles the liquid, a difference in pressure moves it"
  // Where the liquid is, and when it covers the outlets, is LunCo.Storage.TankLiquid: one for each tank, beside this model.
  parameter Real pace = 1 "Seconds of the process in each second of the simulation";
  parameter Real load_kg = 100000 "Propellant to hand over";
  parameter Real from_start_kg = 101000 "In the tanks that give, at the start";
  parameter Real to_start_kg = 600000 "In the tanks that receive, at the start";
  parameter Real hardware_kg = 256000 "Both ships without propellant";
  parameter Real mixture = 3.6 "Oxygen to methane, by mass";
  parameter Real lox_kgm3 = 1140;
  parameter Real ch4_kgm3 = 424;
  parameter Real tank_area_m2 = 60.8 "Inside of a tank 8.8 m wide";
  // Settling
  parameter Real wait_s = 110 "From the start until the push begins";
  parameter Real settle_mps2 = 1e-3 "Push along the hull (m/s2): a ten-thousandth of a g";
  parameter Real isp_s = 280 "Of the settling thrusters";
  parameter Real surface_tension = 0.0132 "Liquid oxygen (N/m)";
  // Line
  parameter Real give_pa = 3.0e5 "Pressure over the liquid that leaves";
  parameter Real take_pa = 1.5e5 "Pressure in the tank that receives";
  parameter Real pipe_m = 0.25 "Inner width of each line";
  parameter Real loss_k = 6 "Loss of the line, in dynamic heads";
  parameter Real chill_kg = 1000 "Boils off to cool the lines and valves";
  parameter Real valve_s = 8 "Time in which a valve opens";
  input Real covered_lox = 0 "1 when liquid covers the oxygen outlet of the ship that gives";
  input Real covered_ch4 = 0 "The same for methane";
  output Real clock_s(start = 0, fixed = true) "Process time";
  output Real given_lox_kg(start = 0, fixed = true);
  output Real given_ch4_kg(start = 0, fixed = true);
  output Real settling_kg(start = 0, fixed = true) "Burnt to settle";
  output Real push_mps2 "Acceleration of both ships along the hull, as an accelerometer reads it";
  output Real push_micro_g "The same in millionths of a g";
  output Real opening "0 to 1: how far the valves are open";
  output Real from_lox_kg, from_ch4_kg, to_lox_kg, to_ch4_kg;
  output Real from_lox_m, from_ch4_m, to_lox_m, to_ch4_m "Depth of the liquid";
  output Real lox_kgs, ch4_kgs, flow_kgs;
  output Real from_lox_kgs, from_ch4_kgs, to_lox_kgs, to_ch4_kgs "What each tank gets; below 0 it gives";
  output Real lox_mps, ch4_mps "Speed in the lines";
  output Real moved_kg, moved_t "Arrived in the other ship";
  output Real to_t, to_percent;
  output Real settle_n, bond "Thrust that settles; weight of the liquid against its surface tension";
  output Real jet_level "Share of eight axial thrusters of 3870 N, four on each ship: they push in pulses";
  output Real jet_gas "Their gas in the picture: the full jet while they push, as pulses run together in a time-lapse";
  output Real lox_level, ch4_level "Flow against its full value, for the picture";
  output Real lox_shift_m(start = 0, fixed = true), ch4_shift_m(start = 0, fixed = true) "How far the pattern on the lines has run, for the picture: 5 and 7 m/s of film at full flow";
  output Real done;
  output Real lost_kg "Used to cool the lines";
protected
  Real valve(start = 0, fixed = true);
  Real lox_open, ch4_open, share;
equation
  der(clock_s) = pace;
  share = mixture/(1 + mixture);
  done = if given_lox_kg + given_ch4_kg >= load_kg + chill_kg - 5 then 1 else 0;
  push_mps2 = if done > 0.5 or clock_s < wait_s then 0 else settle_mps2;
  settle_n = push_mps2*(hardware_kg + from_start_kg + to_start_kg);
  push_micro_g = push_mps2/9.80665*1e6;
  jet_level = settle_n/(8*3870);
  jet_gas = if push_mps2 <= 0 then 0 else 1;
  der(settling_kg) = pace*settle_n/(isp_s*9.80665);
  bond = lox_kgm3*settle_mps2*4.4^2/surface_tension;
  // Once open they stay open: the flow itself is not checked for gas.
  der(valve) = if valve < 1 and (valve > 0 or covered_lox > 0.5 and covered_ch4 > 0.5) then pace/valve_s else 0;
  opening = valve;
  // Each line shuts softly over its last tonne.
  lox_open = valve*min(1, max(0, (share*(load_kg + chill_kg) - given_lox_kg)/800));
  ch4_open = valve*min(1, max(0, ((1 - share)*(load_kg + chill_kg) - given_ch4_kg)/800));
  lox_mps = lox_open*sqrt(2*(give_pa - take_pa)/(lox_kgm3*loss_k));
  ch4_mps = ch4_open*sqrt(2*(give_pa - take_pa)/(ch4_kgm3*loss_k));
  lox_kgs = lox_kgm3*3.141592653589793/4*pipe_m^2*lox_mps;
  ch4_kgs = ch4_kgm3*3.141592653589793/4*pipe_m^2*ch4_mps;
  flow_kgs = lox_kgs + ch4_kgs;
  from_lox_kgs = -lox_kgs;
  from_ch4_kgs = -ch4_kgs;
  to_lox_kgs = lox_kgs;
  to_ch4_kgs = ch4_kgs;
  lox_level = lox_open;
  ch4_level = ch4_open;
  der(lox_shift_m) = 5*lox_open;
  der(ch4_shift_m) = 7*ch4_open;
  der(given_lox_kg) = pace*lox_kgs;
  der(given_ch4_kg) = pace*ch4_kgs;
  lost_kg = min(chill_kg, given_lox_kg + given_ch4_kg);
  moved_kg = given_lox_kg + given_ch4_kg - lost_kg;
  moved_t = moved_kg/1000;
  from_lox_kg = share*from_start_kg - given_lox_kg;
  from_ch4_kg = (1 - share)*from_start_kg - given_ch4_kg;
  to_lox_kg = share*to_start_kg + given_lox_kg - share*lost_kg;
  to_ch4_kg = (1 - share)*to_start_kg + given_ch4_kg - (1 - share)*lost_kg;
  to_t = (to_lox_kg + to_ch4_kg)/1000;
  to_percent = to_t/16;
  from_lox_m = from_lox_kg/(lox_kgm3*tank_area_m2);
  from_ch4_m = from_ch4_kg/(ch4_kgm3*tank_area_m2);
  to_lox_m = to_lox_kg/(lox_kgm3*tank_area_m2);
  to_ch4_m = to_ch4_kg/(ch4_kgm3*tank_area_m2);
end Transfer;
