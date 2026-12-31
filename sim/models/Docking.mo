model Docking
  "One ship flies the last metres to the depot on its attitude thrusters, touches and is latched"
  // Axes: x along the orbit, y up from the Earth, z = x cross y. The depot stands at the origin and holds that frame.
  // The ship comes from -x with its back towards +x. Flight software and thrusters run at a fixed step, as on a real
  // flight computer: 32 thrusters, each either open or shut, chosen from the wanted force and torque.
  //
  // Thrusters: eight pods, four round the hull at each of two heights, 45 deg off the back so that a ship which brakes
  // blows past the depot. Every pod has four: one straight out, two along the hull's circumference, one along the axis
  // (upwards in the upper pods, downwards in the lower ones). Number = 4*(pod-1) + 1 out, 2 and 3 sideways, 4 axial.
  parameter Real step_s = 1/60 "Step of the flight computer (s)";
  parameter Real orbit_rate(unit = "rad/s") = 1.1313e-3 "Turn rate of the orbit: 400 km";
  parameter Real ship_kg = 236000 "Ship with its load (kg)";
  parameter Real depot_kg = 700000 "Depot with what it holds (kg)";
  parameter Real length_m = 52.1 "For the moments of inertia";
  parameter Real radius_m = 4.5;
  parameter Real pod_radius_m = 4.62 "Thrusters from the ship's axis";
  parameter Real upper_m = 14 "Upper pods above the ship's origin";
  parameter Real lower_m = -15 "Lower pods";
  parameter Real com_m = -9 "Centre of mass above the ship's origin";
  parameter Real thruster_n = 3870 "One thruster: the Space Shuttle's primary (N)";
  parameter Real isp_s = 280 "Specific impulse (s)";
  parameter Real min_pulse_s = 0.08 "Shortest pulse, as the Space Shuttle's (s)";
  parameter Real cycle_s = 0.4 "Time between two decisions on the pulses (s)";
  // Start
  parameter Real start_x_m = -34 "Ship's axis from the depot's";
  parameter Real start_y_m = 0.7;
  parameter Real start_z_m = -0.9;
  parameter Real start_vx_mps = 0.62;
  parameter Real start_vy_mps = -0.02;
  parameter Real start_vz_mps = 0.03;
  parameter Real start_roll_deg = 4 "About the hull's axis";
  parameter Real start_pitch_deg = 1.6;
  parameter Real start_yaw_deg = -1.8;
  // Guidance
  parameter Real contact_m = 10.4 "Between the axes when the probes touch";
  parameter Real latched_m = 9.9 "and when the latches have pulled the ships together";
  parameter Real contact_mps = 0.065 "Closing speed asked for at contact (m/s)";
  parameter Real closing_rate = 0.035 "Closing speed asked for, for each metre left (1/s)";
  parameter Real fastest_mps = 0.6;
  parameter Real position_gain = 0.10 "(1/s)";
  parameter Real speed_gain = 0.45 "(1/s)";
  parameter Real attitude_gain = 0.22 "(1/s)";
  parameter Real rate_gain = 0.7 "(1/s)";
  // What the probes accept: International Docking System Standard, initial contact conditions
  parameter Real accept_closing_mps = 0.10;
  parameter Real accept_lateral_m = 0.10;
  parameter Real accept_lateral_mps = 0.04;
  parameter Real accept_angle_deg = 4.0;
  // Probes and latches
  parameter Real latch_frequency = 0.9 "Of the ships on the latches (rad/s)";
  parameter Real pull_s = 9 "Time in which the latches draw the ships together (s)";
  output Real x_m, y_m, z_m "Ship's origin from the depot's";
  output Real quat_w, quat_x, quat_y, quat_z "Turn of the ship from its docked attitude, frame axes";
  output Real gap_m "Left before the probes touch";
  output Real closing_mps;
  output Real lateral_m, lateral_mps;
  output Real angle_deg;
  output Real captured "1 once the latches hold";
  output Real refused "1 when the ship touched outside the limits";
  output Real contact_time_s, contact_closing_mps, contact_lateral_m, contact_lateral_mps, contact_angle_deg;
  output Real propellant_kg "Burnt by the thrusters";
  output Real pulses "Number of pulses fired";
  output Real shortest_pulse_s;
  output Real toward_depot_ns "Impulse of gas blown at the depot inside 30 m, by thrusters that should be shut (N.s)";
  output Real jet_1;
  output Real jet_2;
  output Real jet_3;
  output Real jet_4;
  output Real jet_5;
  output Real jet_6;
  output Real jet_7;
  output Real jet_8;
  output Real jet_9;
  output Real jet_10;
  output Real jet_11;
  output Real jet_12;
  output Real jet_13;
  output Real jet_14;
  output Real jet_15;
  output Real jet_16;
  output Real jet_17;
  output Real jet_18;
  output Real jet_19;
  output Real jet_20;
  output Real jet_21;
  output Real jet_22;
  output Real jet_23;
  output Real jet_24;
  output Real jet_25;
  output Real jet_26;
  output Real jet_27;
  output Real jet_28;
  output Real jet_29;
  output Real jet_30;
  output Real jet_31;
  output Real jet_32;
protected
  parameter Real deg = 0.017453292519943295;
  parameter Real long_kgm2 = ship_kg*(length_m^2/12 + radius_m^2/4)*0.8;
  parameter Real roll_kgm2 = ship_kg*radius_m^2*0.6;
  function flightStep "One step of the flight computer, its thrusters and the ship"
    input Real s[127] "State: 31 values named below, then on-time owed, on-time left and glow of 32 thrusters";
    input Real step_s;
    input Real orbit_rate;
    input Real ship_kg;
    input Real depot_kg;
    input Real length_m;
    input Real radius_m;
    input Real pod_radius_m;
    input Real upper_m;
    input Real lower_m;
    input Real com_m;
    input Real thruster_n;
    input Real isp_s;
    input Real min_pulse_s;
    input Real cycle_s;
    input Real contact_m;
    input Real latched_m;
    input Real contact_mps;
    input Real closing_rate;
    input Real fastest_mps;
    input Real position_gain;
    input Real speed_gain;
    input Real attitude_gain;
    input Real rate_gain;
    input Real accept_closing_mps;
    input Real accept_lateral_m;
    input Real accept_lateral_mps;
    input Real accept_angle_deg;
    input Real latch_frequency;
    input Real pull_s;
    input Real long_kgm2;
    input Real roll_kgm2;
    output Real n[127];
  protected
    constant Real g0 = 9.80665, deg = 0.017453292519943295, s2 = 0.7071067811865476;
    constant Real dx[4] = {s2, -s2, -s2, s2} "Direction of each pod from the hull's axis; pods 1 and 4 face the depot";
    constant Real dz[4] = {s2, s2, -s2, -s2};
    Real x_m, y_m, z_m, quat_w, quat_x, quat_y, quat_z, vx, vy, vz, wx, wy, wz, gap_m, closing_mps, lateral_m, lateral_mps, angle_deg, captured, refused, contact_time_s, contact_closing_mps, contact_lateral_m, contact_lateral_mps, contact_angle_deg, propellant_kg, pulses, shortest_pulse_s, toward_depot_ns, cycle, clock;
    Real owed[32], left[32], want[32];
    Real f[3], t[3], ff[3], tt[3], lx[2], lz[2], e[3], dq[4], q, on, share, ax, ay, az, vref, pull, qn, near, h, k0, arm, sx, sz, gain;
  algorithm
    want := zeros(32);
    owed := zeros(32);
    left := zeros(32);
    ff := zeros(3);
    tt := zeros(3);
    lx := zeros(2);
    lz := zeros(2);
    f := zeros(3);
    t := zeros(3);
    e := zeros(3);
    dq := zeros(4);
    n := zeros(127);
    clock := s[31] + step_s;
    // ---- where the ship is
    e[1] := 2*s[5]; e[2] := 2*s[6]; e[3] := 2*s[7];
    // The guidance steers the middle of the four probes, at the ship's origin.
    vref := min(fastest_mps, contact_mps + closing_rate*max(0, s[14]));
    // ---- wanted force and torque, frame axes; the ship stays within degrees of them
    f[1] := ship_kg*(speed_gain*(vref - s[8]) + 2*orbit_rate*s[9]);
    f[2] := ship_kg*(speed_gain*(-position_gain*s[2] - s[9]) - 3*orbit_rate^2*s[2] - 2*orbit_rate*s[8]);
    f[3] := ship_kg*(speed_gain*(-position_gain*s[3] - s[10]) + orbit_rate^2*s[3]);
    t[1] := long_kgm2*rate_gain*(-attitude_gain*e[1] - s[11]);
    t[2] := roll_kgm2*rate_gain*(-attitude_gain*e[2] - s[12]);
    t[3] := long_kgm2*rate_gain*(-attitude_gain*e[3] - s[13]);
    near := if s[14] < 30 then 1 else 0;
    cycle := s[30] + step_s;
    // ---- share the work among the thrusters, once a cycle
    // Side force at each height that gives both the force and the torque about the centre of mass.
    h := upper_m - lower_m;
    lx[1] := (-t[3] - (lower_m - com_m)*f[1])/h; lx[2] := f[1] - lx[1];
    lz[1] := (t[1] - (lower_m - com_m)*f[3])/h; lz[2] := f[3] - lz[1];
    for l in 1:2 loop
      for p in 1:4 loop
        // Gas blown along +d(p) pushes along -d(p): the pod itself, and the sideways thrusters of its two neighbours.
        // Those of the pods beside the depot would blow across it; near the depot the pod itself does it all.
        q := max(0, -(lx[l]*dx[p] + lz[l]*dz[p]))/thruster_n;
        share := if near > 0.5 and dx[p] > 0 then 1 else 1/3;
        want[16*(l-1) + 4*(p-1) + 1] := share*q;
        want[16*(l-1) + 4*(if p == 4 then 0 else p) + 2] := (1 - share)/2*q;
        want[16*(l-1) + 4*(if p == 1 then 3 else p - 2) + 3] := (1 - share)/2*q;
      end for;
    end for;
    q := t[2]/(8*pod_radius_m*thruster_n);
    for l in 1:2 loop
      for p in 1:4 loop
        // Sideways thruster 2 of a pod blows towards the pod before it, 3 towards the pod after it.
        want[16*(l-1) + 4*(p-1) + 2] := want[16*(l-1) + 4*(p-1) + 2] + max(0, -q);
        want[16*(l-1) + 4*(p-1) + 3] := want[16*(l-1) + 4*(p-1) + 3] + max(0, q);
        want[16*(l-1) + 4*(p-1) + 4] := max(0, if l == 1 then -f[2] else f[2])/(4*thruster_n);
      end for;
    end for;
    on := if cycle >= cycle_s then 1 else 0;
    if on > 0.5 then
      cycle := 0;
    end if;
    ff[1] := 0; ff[2] := 0; ff[3] := 0; tt[1] := 0; tt[2] := 0; tt[3] := 0; gain := 0;
    pulses := s[27]; shortest_pulse_s := s[28]; toward_depot_ns := s[29];
    for i in 1:32 loop
      owed[i] := s[31 + i]; left[i] := max(0, s[63 + i] - step_s);
      if on > 0.5 and s[19] + s[20] < 0.5 then
        // A pulse shorter than the shortest one is saved up; what is not needed any more is forgotten.
        owed[i] := min(cycle_s, 0.75*owed[i] + want[i]*cycle_s);
        if owed[i] >= min_pulse_s and left[i] < 0.5*step_s then
          left[i] := step_s*floor(owed[i]/step_s + 0.5);
          owed[i] := owed[i] - left[i];
          pulses := pulses + 1;
          shortest_pulse_s := min(shortest_pulse_s, left[i]);
        end if;
      end if;
      if s[19] + s[20] > 0.5 then
        left[i] := 0;
      end if;
    end for;
    // ---- what the open thrusters do to the ship
    for l in 1:2 loop
      arm := (if l == 1 then upper_m else lower_m) - com_m;
      for p in 1:4 loop
        for j in 1:4 loop
          k0 := if left[16*(l-1) + 4*(p-1) + j] > 0.5*step_s then thruster_n else 0;
          sx := if j == 1 then dx[p] elseif j == 2 then dz[p] elseif j == 3 then -dz[p] else 0;
          sz := if j == 1 then dz[p] elseif j == 2 then -dx[p] elseif j == 3 then dx[p] else 0;
          ax := -k0*sx; az := -k0*sz; ay := if j == 4 then (if l == 1 then -k0 else k0) else 0;
          ff[1] := ff[1] + ax; ff[2] := ff[2] + ay; ff[3] := ff[3] + az;
          tt[1] := tt[1] + arm*az - pod_radius_m*dz[p]*ay;
          tt[2] := tt[2] + pod_radius_m*(dz[p]*ax - dx[p]*az);
          tt[3] := tt[3] + pod_radius_m*dx[p]*ay - arm*ax;
          gain := gain + k0;
          toward_depot_ns := toward_depot_ns
            + (if near > 0.5 and ((p == 1 and j == 2) or (p == 4 and j == 3)) then k0*step_s else 0);
        end for;
      end for;
    end for;
    propellant_kg := s[26] + gain*step_s/(isp_s*g0);
    // ---- contact
    gap_m := -s[1] - contact_m;
    captured := s[19]; refused := s[20]; contact_time_s := s[21];
    contact_closing_mps := s[22]; contact_lateral_m := s[23];
    contact_lateral_mps := s[24]; contact_angle_deg := s[25];
    if gap_m <= 0 and s[19] + s[20] < 0.5 then
      contact_time_s := clock; contact_closing_mps := s[8];
      contact_lateral_m := sqrt(s[2]^2 + s[3]^2); contact_lateral_mps := sqrt(s[9]^2 + s[10]^2);
      contact_angle_deg := sqrt(e[1]^2 + e[2]^2 + e[3]^2)/deg;
      if contact_closing_mps <= accept_closing_mps and contact_lateral_m <= accept_lateral_m
         and contact_lateral_mps <= accept_lateral_mps and contact_angle_deg <= accept_angle_deg then
        captured := 1;
      else
        refused := 1;
      end if;
    end if;
    // Latches: a damped spring on the reduced mass of the two ships. Without them the probes only push back.
    ax := 0; ay := 0; az := 0;
    if captured > 0.5 then
      q := min(1, max(0, (clock - contact_time_s)/pull_s)); q := q*q*(3 - 2*q);
      pull := -(contact_m + (latched_m - contact_m)*q);
      ax := latch_frequency^2*(pull - s[1]) - 2*latch_frequency*s[8];
      ay := -latch_frequency^2*s[2] - 2*latch_frequency*s[9];
      az := -latch_frequency^2*s[3] - 2*latch_frequency*s[10];
      tt[1] := long_kgm2*(-latch_frequency^2*e[1] - 2*latch_frequency*s[11]);
      tt[2] := roll_kgm2*(-latch_frequency^2*e[2] - 2*latch_frequency*s[12]);
      tt[3] := long_kgm2*(-latch_frequency^2*e[3] - 2*latch_frequency*s[13]);
    elseif gap_m < 0 then
      ax := 0.6*gap_m*(1 + ship_kg/depot_kg) - 0.3*s[8];
    end if;
    // ---- motion near a circular orbit (Clohessy and Wiltshire), and turning
    vx := s[8] + step_s*(ff[1]/ship_kg + ax - 2*orbit_rate*s[9]);
    vy := s[9] + step_s*(ff[2]/ship_kg + ay + 2*orbit_rate*s[8] + 3*orbit_rate^2*s[2]);
    vz := s[10] + step_s*(ff[3]/ship_kg + az - orbit_rate^2*s[3]);
    x_m := s[1] + step_s*vx; y_m := s[2] + step_s*vy; z_m := s[3] + step_s*vz;
    wx := s[11] + step_s*tt[1]/long_kgm2; wy := s[12] + step_s*tt[2]/roll_kgm2; wz := s[13] + step_s*tt[3]/long_kgm2;
    dq[1] := s[4] - 0.5*step_s*(wx*s[5] + wy*s[6] + wz*s[7]);
    dq[2] := s[5] + 0.5*step_s*(wx*s[4] + wy*s[7] - wz*s[6]);
    dq[3] := s[6] + 0.5*step_s*(wy*s[4] + wz*s[5] - wx*s[7]);
    dq[4] := s[7] + 0.5*step_s*(wz*s[4] + wx*s[6] - wy*s[5]);
    qn := sqrt(dq[1]^2 + dq[2]^2 + dq[3]^2 + dq[4]^2);
    quat_w := dq[1]/qn; quat_x := dq[2]/qn; quat_y := dq[3]/qn; quat_z := dq[4]/qn;
    closing_mps := vx; lateral_m := sqrt(y_m^2 + z_m^2); lateral_mps := sqrt(vy^2 + vz^2);
    angle_deg := 2*sqrt(quat_x^2 + quat_y^2 + quat_z^2)/deg;
    n[1] := x_m;
    n[2] := y_m;
    n[3] := z_m;
    n[4] := quat_w;
    n[5] := quat_x;
    n[6] := quat_y;
    n[7] := quat_z;
    n[8] := vx;
    n[9] := vy;
    n[10] := vz;
    n[11] := wx;
    n[12] := wy;
    n[13] := wz;
    n[14] := gap_m;
    n[15] := closing_mps;
    n[16] := lateral_m;
    n[17] := lateral_mps;
    n[18] := angle_deg;
    n[19] := captured;
    n[20] := refused;
    n[21] := contact_time_s;
    n[22] := contact_closing_mps;
    n[23] := contact_lateral_m;
    n[24] := contact_lateral_mps;
    n[25] := contact_angle_deg;
    n[26] := propellant_kg;
    n[27] := pulses;
    n[28] := shortest_pulse_s;
    n[29] := toward_depot_ns;
    n[30] := cycle;
    n[31] := clock;
    for i in 1:32 loop
      n[31 + i] := owed[i];
      n[63 + i] := left[i];
      // The jet is there at once and clears within two pictures.
      n[95 + i] := max(if left[i] > 0.5*step_s then 1 else 0, 0.62*s[95 + i]);
    end for;
  end flightStep;
  discrete Real s[127];
initial equation
  s[1] = start_x_m;
  s[2] = start_y_m;
  s[3] = start_z_m;
  s[4] = sqrt(1 - (start_roll_deg^2 + start_pitch_deg^2 + start_yaw_deg^2)*deg^2/4);
  s[5] = start_yaw_deg*deg/2;
  s[6] = start_roll_deg*deg/2;
  s[7] = start_pitch_deg*deg/2;
  s[8] = start_vx_mps;
  s[9] = start_vy_mps;
  s[10] = start_vz_mps;
  s[11] = 0.0006;
  s[12] = -0.0012;
  s[13] = 0.0008;
  s[14] = -start_x_m - contact_m;
  s[15] = start_vx_mps;
  s[16] = 0;
  s[17] = 0;
  s[18] = 0;
  s[19] = 0;
  s[20] = 0;
  s[21] = -1;
  s[22] = 0;
  s[23] = 0;
  s[24] = 0;
  s[25] = 0;
  s[26] = 0;
  s[27] = 0;
  s[28] = 10;
  s[29] = 0;
  s[30] = 10;
  s[31] = 0;
  for i in 32:127 loop
    s[i] = 0;
  end for;
equation
  when sample(step_s, step_s) then
    s = flightStep(pre(s), step_s, orbit_rate, ship_kg, depot_kg, length_m, radius_m, pod_radius_m, upper_m, lower_m, com_m, thruster_n, isp_s, min_pulse_s, cycle_s, contact_m, latched_m, contact_mps, closing_rate, fastest_mps, position_gain, speed_gain, attitude_gain, rate_gain, accept_closing_mps, accept_lateral_m, accept_lateral_mps, accept_angle_deg, latch_frequency, pull_s, long_kgm2, roll_kgm2);
  end when;
  x_m = s[1];
  y_m = s[2];
  z_m = s[3];
  quat_w = s[4];
  quat_x = s[5];
  quat_y = s[6];
  quat_z = s[7];
  gap_m = s[14];
  closing_mps = s[15];
  lateral_m = s[16];
  lateral_mps = s[17];
  angle_deg = s[18];
  captured = s[19];
  refused = s[20];
  contact_time_s = s[21];
  contact_closing_mps = s[22];
  contact_lateral_m = s[23];
  contact_lateral_mps = s[24];
  contact_angle_deg = s[25];
  propellant_kg = s[26];
  pulses = s[27];
  shortest_pulse_s = s[28];
  toward_depot_ns = s[29];
  jet_1 = s[96];
  jet_2 = s[97];
  jet_3 = s[98];
  jet_4 = s[99];
  jet_5 = s[100];
  jet_6 = s[101];
  jet_7 = s[102];
  jet_8 = s[103];
  jet_9 = s[104];
  jet_10 = s[105];
  jet_11 = s[106];
  jet_12 = s[107];
  jet_13 = s[108];
  jet_14 = s[109];
  jet_15 = s[110];
  jet_16 = s[111];
  jet_17 = s[112];
  jet_18 = s[113];
  jet_19 = s[114];
  jet_20 = s[115];
  jet_21 = s[116];
  jet_22 = s[117];
  jet_23 = s[118];
  jet_24 = s[119];
  jet_25 = s[120];
  jet_26 = s[121];
  jet_27 = s[122];
  jet_28 = s[123];
  jet_29 = s[124];
  jet_30 = s[125];
  jet_31 = s[126];
  jet_32 = s[127];
end Docking;
