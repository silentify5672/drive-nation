-- Shared between PedestrianServer (writes) and TrafficServer (reads, so AI cars stop for people).
-- list = { { pos = Vector3, vel = Vector3 }, ... }  (refreshed about 20 times a second)
return { list = {} }
