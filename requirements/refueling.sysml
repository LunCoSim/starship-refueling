package Refueling {
    private import ScalarValues::*;

    attribute def SourceLocator :> String;
    enum def EvidenceSourceRole { Reference; StudyAssumption; }
    part def EvidenceSource {
        attribute role : EvidenceSourceRole;
        attribute locator : SourceLocator;
    }
    part def RequirementEvidence {
        ref targetRequirement : SysML::RequirementUsage;
        ref part sources : EvidenceSource[0..*];
    }

    // Structure: one part per model in sim/models, wired in sim/scenes.
    part def Docking;
    part def Transfer;
    part def Campaign;
    part def Departure;
    part def OrbitRefueling {
        part docking : Docking;
        part transfer : Transfer;
        part campaign : Campaign;
        part departure : Departure;
    }
    part refueling : OrbitRefueling;

    constraint def ContactWithinLimits { in closingMps : Real; in lateralM : Real; in lateralMps : Real; in angleDeg : Real; closingMps >= 0.05 and closingMps <= 0.10 and lateralM >= 0.0 and lateralM <= 0.10 and lateralMps >= 0.0 and lateralMps <= 0.04 and angleDeg >= 0.0 and angleDeg <= 4.0; }
    constraint def HeldTogether { in captured : Real; in gapErrorM : Real; captured > 0.5 and gapErrorM >= 0.0 and gapErrorM <= 0.02; }
    constraint def PulseLongEnough { in seconds : Real; seconds >= 0.08; }
    constraint def NoFailedChecks { in failedChecks : Integer; failedChecks == 0; }
    constraint def MassBalance { in tonnes : Real; tonnes >= 0.0 and tonnes <= 0.1; }
    constraint def SettledFirst { in fallenAtOpening : Real; in bondNumber : Real; fallenAtOpening >= 0.95 and bondNumber >= 100.0; }
    constraint def LoadArrived { in tonnesShort : Real; tonnesShort >= -0.1 and tonnesShort <= 1.1; }
    constraint def SameCount { in difference : Real; difference >= -0.01 and difference <= 0.01; }
    constraint def PublishedRange { in tankers : Real; tankers >= 8.0 and tankers <= 16.0; }
    constraint def ApogeeAtMoon { in apogeeKm : Real; apogeeKm >= 384400.0 and apogeeKm <= 430000.0; }
    constraint def SameSpeedChange { in errorMps : Real; errorMps >= 0.0 and errorMps <= 5.0; }
    constraint def BurnInBudget { in mps : Real; mps >= 3000.0 and mps <= 3213.0; }

    constraint def LeftInOrbit { in errorT : Real; errorT >= 0.0 and errorT <= 5.0; }
    requirement def ArrivalPropellant {
        doc /* The lunar Starship shall reach orbit with the 74.8 t of propellant that Campaign.mo starts with, within 5 t. Rationale: the parts must make one mission. Verification: test. */
        require LeftInOrbit;
    }
    requirement def SoftContact {
        doc /* The probes shall touch at 0.05 to 0.10 m/s, no more than 0.10 m off centre, 0.04 m/s sideways and 4 degrees askew. Rationale: initial contact conditions of the International Docking System Standard, table 3.3.1.1-2. Verification: test. */
        require ContactWithinLimits;
    }
    requirement def Latched {
        doc /* After contact the latches shall hold and draw the ships to within 2 cm of their docked distance. Rationale: the lines can only be joined then. Verification: test. */
        require HeldTogether;
    }
    requirement def ShortestPulse {
        doc /* No thruster shall fire for less than 0.08 s. Rationale: shortest pulse of the Space Shuttle's primary thrusters. Verification: test. */
        require PulseLongEnough;
    }
    requirement def HardContactRefused {
        doc /* When the ship comes in faster than the limits, the twin shall refuse it and never report it docked. Rationale: a test that cannot fail shows nothing. Verification: test. */
        require NoFailedChecks;
    }
    requirement def PropellantKept {
        doc /* What leaves one ship shall be what arrives in the other and what cools the lines, within 0.1 t. Rationale: conservation of mass. Verification: test. */
        require MassBalance;
    }
    requirement def LiquidSettled {
        doc /* The liquid shall lie at the bottom of the tanks before the valves open, and the push shall outweigh its surface tension a hundred times. Rationale: otherwise the lines draw gas. Verification: test. */
        require SettledFirst;
    }
    requirement def Delivered {
        doc /* The other ship shall get the load, less no more than the 1 t that cools the lines. Verification: test. */
        require LoadArrived;
    }
    requirement def TankerCount {
        doc /* The number of tankers shall be the one that the rocket equation and a flight-by-flight sum give without the model. Rationale: independent calculation. Verification: test. */
        require SameCount;
    }
    requirement def TankersPlausible {
        doc /* The mission shall need 8 to 16 tankers. Rationale: the range that has been published for this lander. Verification: test. */
        require PublishedRange;
    }
    requirement def ReachesMoon {
        doc /* The burn shall stop on an orbit that reaches the Moon's mean distance and no more than 45,600 km beyond it. Verification: test. */
        require ApogeeAtMoon;
    }
    requirement def RocketEquation {
        doc /* The speed change of the burn shall be that of the rocket equation within 5 m/s. Rationale: independent calculation. Verification: test. */
        require SameSpeedChange;
    }
    requirement def BudgetHolds {
        doc /* The burn shall take no more than the 3150 m/s and 2 % reserve that Campaign.mo sets aside. Rationale: otherwise the tanker count is wrong. Verification: test. */
        require BurnInBudget;
    }
    requirement <'RF-001'> softContact : SoftContact { subject design : OrbitRefueling; }
    requirement <'RF-002'> latched : Latched { subject design : OrbitRefueling; }
    requirement <'RF-003'> shortestPulse : ShortestPulse { subject design : OrbitRefueling; }
    requirement <'RF-004'> hardContactRefused : HardContactRefused { subject design : OrbitRefueling; }
    requirement <'RF-005'> propellantKept : PropellantKept { subject design : OrbitRefueling; }
    requirement <'RF-006'> liquidSettled : LiquidSettled { subject design : OrbitRefueling; }
    requirement <'RF-007'> delivered : Delivered { subject design : OrbitRefueling; }
    requirement <'RF-008'> tankerCount : TankerCount { subject design : OrbitRefueling; }
    requirement <'RF-009'> tankersPlausible : TankersPlausible { subject design : OrbitRefueling; }
    requirement <'RF-010'> reachesMoon : ReachesMoon { subject design : OrbitRefueling; }
    requirement <'RF-011'> rocketEquation : RocketEquation { subject design : OrbitRefueling; }
    requirement <'RF-012'> budgetHolds : BudgetHolds { subject design : OrbitRefueling; }
    requirement <'RF-013'> arrivalPropellant : ArrivalPropellant { subject design : OrbitRefueling; }
    satisfy arrivalPropellant by refueling;
    satisfy softContact by refueling;
    satisfy latched by refueling;
    satisfy shortestPulse by refueling;
    satisfy hardContactRefused by refueling;
    satisfy propellantKept by refueling;
    satisfy liquidSettled by refueling;
    satisfy delivered by refueling;
    satisfy tankerCount by refueling;
    satisfy tankersPlausible by refueling;
    satisfy reachesMoon by refueling;
    satisfy rocketEquation by refueling;
    satisfy budgetHolds by refueling;

    verification def LanderReachesOrbit {
        subject design : OrbitRefueling;
        objective {
            verify arrivalPropellant;
        }
    }
    verification def TankerDocks {
        subject design : OrbitRefueling;
        objective {
            verify softContact;
            verify latched;
            verify shortestPulse;
        }
    }
    verification def LanderDocks {
        subject design : OrbitRefueling;
        objective {
            verify softContact;
            verify latched;
            verify shortestPulse;
        }
    }
    verification def HardContactIsRefused {
        subject design : OrbitRefueling;
        objective {
            verify hardContactRefused;
        }
    }
    verification def PropellantTransferred {
        subject design : OrbitRefueling;
        objective {
            verify propellantKept;
            verify liquidSettled;
            verify delivered;
        }
    }
    verification def LanderFilled {
        subject design : OrbitRefueling;
        objective {
            verify propellantKept;
            verify liquidSettled;
            verify delivered;
        }
    }
    verification def DepotFilled {
        subject design : OrbitRefueling;
        objective {
            verify tankerCount;
            verify tankersPlausible;
        }
    }
    verification def LeavesForTheMoon {
        subject design : OrbitRefueling;
        objective {
            verify reachesMoon;
            verify rocketEquation;
            verify budgetHolds;
        }
    }

    part idss : EvidenceSource { attribute redefines role = EvidenceSourceRole::Reference; attribute redefines locator = "https://internationaldockingstandard.com/download/IDSS_IDD_Revision_E_TAGGED.pdf"; }
    part shuttle : EvidenceSource { attribute redefines role = EvidenceSourceRole::Reference; attribute redefines locator = "https://www.globalsecurity.org/space/library/report/1988/sts-rcs.html"; }
    part settling : EvidenceSource { attribute redefines role = EvidenceSourceRole::Reference; attribute redefines locator = "https://ntrs.nasa.gov/api/citations/20220018513/downloads/AIAA%20SciTech%202023%20-%20Operational%20Techniques%20for%20CFM.pdf"; }
    part payload : EvidenceSource { attribute redefines role = EvidenceSourceRole::Reference; attribute redefines locator = "https://payloadspace.com/spacex-may-test-propellant-transfer-on-next-starship-flight/"; }
    part study : EvidenceSource { attribute redefines role = EvidenceSourceRole::StudyAssumption; attribute redefines locator = "docs/MODEL.md"; }
    part softContactEvidence : RequirementEvidence { ref redefines targetRequirement = softContact; ref part redefines sources = (idss); }
    part latchedEvidence : RequirementEvidence { ref redefines targetRequirement = latched; ref part redefines sources = (study); }
    part shortestPulseEvidence : RequirementEvidence { ref redefines targetRequirement = shortestPulse; ref part redefines sources = (shuttle); }
    part hardContactRefusedEvidence : RequirementEvidence { ref redefines targetRequirement = hardContactRefused; ref part redefines sources = (study); }
    part propellantKeptEvidence : RequirementEvidence { ref redefines targetRequirement = propellantKept; ref part redefines sources = (study); }
    part liquidSettledEvidence : RequirementEvidence { ref redefines targetRequirement = liquidSettled; ref part redefines sources = (settling); }
    part deliveredEvidence : RequirementEvidence { ref redefines targetRequirement = delivered; ref part redefines sources = (study); }
    part tankerCountEvidence : RequirementEvidence { ref redefines targetRequirement = tankerCount; ref part redefines sources = (study); }
    part tankersPlausibleEvidence : RequirementEvidence { ref redefines targetRequirement = tankersPlausible; ref part redefines sources = (payload); }
    part reachesMoonEvidence : RequirementEvidence { ref redefines targetRequirement = reachesMoon; ref part redefines sources = (study); }
    part rocketEquationEvidence : RequirementEvidence { ref redefines targetRequirement = rocketEquation; ref part redefines sources = (study); }
    part budgetHoldsEvidence : RequirementEvidence { ref redefines targetRequirement = budgetHolds; ref part redefines sources = (study); }
    part arrivalPropellantEvidence : RequirementEvidence { ref redefines targetRequirement = arrivalPropellant; ref part redefines sources = (study); }
}
