-- DrivingTests: everything the driving tests share between the server (marking) and the player's screen (guide).
-- Change point values, fail limits, time limits and guide text here.

local T = {}

-- Demerit points: going OVER the limit fails the test.
-- Easier tests for young players (creator, 2026-11-11): most faults are 2-3 points, big ones 4-5,
-- instant fail only for hitting a person or a real crash.
-- (round 49, creator: still too hard) more points allowed, most faults cost less, kerb touches are only
-- a warning in C1 / C2, bays are wider and the car may stick out of them a little.
T.FAIL_LIMIT = { C1 = 30, C2 = 28, C3 = 26, C4 = 24 }

-- How strict each class is. Earlier licences are lenient, C3 and C4 are a bit tougher.
-- WARN_ONLY: minor faults that only get a warning (no points) in that class.
T.WARN_ONLY = {
	C1 = { Signal = true, HandbrakeOn = true, HandbrakePark = true, Hesitation = true, Zebra = true, WrongWayIn = true, EBrakeSlow = true, Jolt = true, Stall = true, Pavement = true, PedClose = true, Kerb = true, WrongTurn = true, Speeding = true, StopLine = true, YellowBox = true, CentreLine = true, Bump = true, EBrakeLate = true },
	C2 = { Signal = true, HandbrakePark = true, Hesitation = true, WrongWayIn = true, Jolt = true, EBrakeSlow = true, PedClose = true, Stall = true, Zebra = true, HandbrakeOn = true, Kerb = true, WrongTurn = true, YellowBox = true, CentreLine = true, Pavement = true },
	C3 = { Signal = true, Hesitation = true, Jolt = true, Stall = true, HandbrakePark = true, WrongTurn = true, Kerb = true },
	C4 = { Hesitation = true },
}
-- demerit points are multiplied by this (rounded)
T.POINT_SCALE = { C1 = 1, C2 = 1, C3 = 1, C4 = 1.1 }
-- how far over the speed limit you can go before it counts, and how far over is an instant fail
T.SPEED_MARGIN = { C1 = 7, C2 = 6, C3 = 5, C4 = 4 }
T.FAR_SPEED = { C1 = 22, C2 = 20, C3 = 17, C4 = 14 }
T.STRICTNESS = {
	C1 = "Very easy - almost every slip is only a warning.",
	C2 = "Easy - most slips are only warnings.",
	C3 = "Fair - most faults count.",
	C4 = "Strict - most faults count, points x1.1.",
}

-- Course time limits in seconds (nil = no limit). Going over = fail.
T.TIME_LIMIT = {
	C3 = { S = 110, Crank = 140 },
	C4 = { S = 85, Crank = 110, Parallel = 160, Vertical = 130 },
}

-- Small faults (demerit points)
T.FAULTS = {
	ZebraPed = { pts = 5, text = "Didn't stop for someone at the zebra crossing" },
	PedCrossing = { pts = 5, text = "Drove onto a crossing while people were crossing" },
	RedLight = { pts = 5, text = "Drove through a red light" },
	Bump = { pts = 3, text = "Bumped into something" },
	PedClose = { pts = 2, text = "Drove fast past someone walking" },
	Kerb = { pts = 1, text = "Touched a kerb or cone" },
	Pavement = { pts = 3, text = "Drove onto the pavement" },
	Signal = { pts = 1, text = "No signal" },
	HandbrakeOn = { pts = 2, text = "Drove with the handbrake on" },
	HandbrakePark = { pts = 2, text = "No handbrake after parking" },
	Stall = { pts = 2, text = "Stalled the engine" },
	Jolt = { pts = 2, text = "Started the engine in gear" },
	Speeding = { pts = 2, text = "Went over the speed limit" },
	StopLine = { pts = 2, text = "Didn't stop fully at the stop line" },
	YellowBox = { pts = 2, text = "Stopped in the yellow box" },
	CentreLine = { pts = 2, text = "Crossed the centre line" },
	Zebra = { pts = 2, text = "Didn't slow down at the zebra" },
	WrongTurn = { pts = 1, text = "Went the wrong way" },
	Hesitation = { pts = 2, text = "Stopped for no reason" },
	EBrakeSlow = { pts = 2, text = "Too slow before the emergency brake" },
	EBrakeLate = { pts = 2, text = "Emergency brake too slow" },
	WrongWayIn = { pts = 2, text = "Parked the wrong way round" },
}

-- Instant fails
T.INSTANT = {
	Pedestrian = "Hit a pedestrian",
	ZebraPed = "Didn't stop for a pedestrian at a zebra crossing",
	PedCrossing = "Drove onto a crossing while people were still crossing",
	RedLight = "Drove through a red light",
	WrongWay = "Drove the wrong way on a one-way road",
	WrongSide = "Drove on the wrong side of the road",
	FarSpeeding = "Went far over the speed limit",
	Collision = "Hit something",
	Reset = "Used Reset during the test",
	LeftCar = "Got out of the car during the test",
	Lost = "Didn't follow the examiner's directions",
	Timeout = "Took too long to do what the examiner asked",
	CourseTime = "Went over the time limit on a course",
	EBrakeFail = "Didn't stop in time at the emergency brake",
	TooMany = "Too many demerit points",
}

-- Course numbers painted on the circuit boards
T.COURSE_NAMES = {
	S = "course 5, the S-course", Crank = "course 6, the crank course", Vertical = "course 7, vertical parking",
	Directional = "course 8, directional change", Parallel = "course 9, parallel parking", Kerbside = "course 10, the kerbside stop",
	EBrake = "course 11, the emergency brake",
}

-- Rules that apply to every test (shown in every guide)
T.GENERAL = {
	"Before moving off: start the engine (Y), release the handbrake (F).",
	"Press Y to start or stop the engine. With manual gears on, start in N.",
	"Signal (Z left / C right) before every turn and when pulling in or out. In C1-C3 a missed signal is only a warning. In the C4 test it counts.",
	"Stop completely at every STOP line. Wait at red lights. Don't stop inside the yellow box.",
	"Keep left. Don't cross the centre line. The circuit's outer loop is ONE WAY (anticlockwise) - going the wrong way is an instant fail.",
	"Speed limits: circuit loop 50, inside the circuit 30, car parks 15, small roads 40, main roads 50, country roads 70, highway: C1 80 / C2 90 / C3 110 / C4 120. Your dashboard shows the limit.",
	"Slow down at zebra crossings.",
	"Touching a kerb or cone = a few points. A gentle bump = points; a real crash or hitting a person = fail.",
	"Getting out of the car or using Reset ends the test as a fail.",
	"Follow the examiner: the text tells you what to do, the yellow arrow above your car points where to go.",
}

T.TESTS = {
	C1 = {
		title = "First car licence",
		where = "Circuit only - about 2-3 min",
		steps = {
			"Emergency brake: speed up, brake hard on STOP.",
			"Through the traffic lights, then the S-course.",
			"Park in a TEST bay.",
		},
		tips = { "No time limit - take the S-course slowly." },
	},
	C2 = {
		title = "Courses",
		where = "Circuit only - about 3-4 min",
		steps = {
			"A parking course and the S-course or crank (random).",
			"Kerbside stop between the parked cars.",
			"Park in a TEST bay.",
		},
		tips = { "Practise every course - you won't know which you'll get." },
	},
	C3 = {
		title = "Timed course + highway",
		where = "Circuit + highway - about 3-4 min",
		steps = {
			"1 timed course (S or crank).",
			"Highway east, round the roundabout, back west.",
			"Take the Main Road exit back to the centre.",
			"Park in a TEST bay.",
		},
		tips = { "Signal left to leave the highway." },
	},
	C4 = {
		title = "Strict timing + real parking",
		where = "Circuit + town - about 4 min",
		steps = {
			"Timed S-course.",
			"Parallel park on High Street (timed).",
			"Back up Main Road.",
			"Park in a TEST bay.",
		},
		tips = { "Up to 24 points allowed - take it slowly." },
	},
}

-- Fee for a test. attempts = how many times you've taken it before, practised = practised in the circuit since then.
function T.fee(baseFee, attempts, practised)
	if attempts > 0 and practised then
		return math.floor(baseFee * 0.6 + 0.5)
	end
	return baseFee
end
T.PRACTICE_NEEDED = 60 -- seconds of driving in the circuit to get the cheaper retake
T.FEES_ACTIVE = false -- money arrives in Stage 2; until then tests are free (the fee is only shown)

return T
