class_name RoadNet
extends RefCounted
## A map's roads as a net a patrol follows (the user, 2026-12-07: "Lets have the Dukes Patrols
## follow the roads"): at the end of the road it walks, it takes up a road that meets that end and
## goes on along it, so its round is the roads themselves and not one lane up and back. A road is
## the points a patrol turns at along it, end to end (VillagePlaces "roads").

const JOIN := 6.0   # metres within which a road runs past another's end: the two meet there


## The ways on from the end of a road: each {"road": which of the roads, "at": the first of its
## points to walk to, "step": +1 or -1 along it from there}. roads: every road's points; from: the
## one being walked (left out: a patrol does not turn back down it); end: where it ends. A road that
## passes the end has two ways on, one each way along it; one that ends there has one.
static func onward(roads: Array, from: int, end: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in roads.size():
		var points: Array = roads[i]
		if i == from or points.size() < 2:
			continue
		var nearest := -1
		var off := JOIN
		for k in points.size() - 1:
			var d := end.distance_to(Geometry2D.get_closest_point_to_segment(end, points[k], points[k + 1]))
			if d <= off:
				off = d
				nearest = k
		if nearest < 0:
			continue
		if end.distance_to(points[nearest + 1]) > JOIN:
			out.append({"road": i, "at": nearest + 1, "step": 1})
		elif nearest + 2 < points.size():
			out.append({"road": i, "at": nearest + 2, "step": 1})
		if end.distance_to(points[nearest]) > JOIN:
			out.append({"road": i, "at": nearest, "step": -1})
		elif nearest > 0:
			out.append({"road": i, "at": nearest - 1, "step": -1})
	return out


## How long a road is, along its points, metres.
static func length(points: Array) -> float:
	var long := 0.0
	for k in points.size() - 1:
		long += (points[k] as Vector2).distance_to(points[k + 1])
	return long
