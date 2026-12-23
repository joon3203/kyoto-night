@tool
class_name City
extends RefCounted
## 압축 교토의 지형과 배치 데이터. +x 동쪽, -z 북쪽, 단위는 미터.
const X0 := -172.0; const X1 := 232.0; const Z0 := -142.0; const Z1 := 142.0
const RV0 := -90.0; const RV1 := -30.0   # 가모강
const BED := -4.1
# [x0,z0,x1,z1,종류] 종류: p=판석 g=자갈 d=흙
const STREETS := [
	[-172,-95,-90,-85,"p"],[-172,-6,-90,6,"p"],[-101,-142,-94.5,142,"p"],[-160,-85,-154,-6,"d"],
	[-30,-95,128,-85,"p"],[-30,-6,132,6,"p"],[-30,-142,-19,142,"d"],[19,-142,25,142,"d"],[68,-142,76,142,"p"],[118.5,-142,125.5,142,"d"],
	[-19,-47,118,-42.5,"d"],[-19,71,190,79,"p"],[-101,71,-90,79,"d"]]
static func ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
static func ground(x: float, z: float) -> float:
	var h := 9.0 * ss(130, 180, x) * ss(42, 60, z) * (1.0 - ss(118, 142, z) * 0.4)
	h += 2.4 * ss(131.5, 137.5, x) * (1.0 - ss(42, 60, z)) * ss(-62, -50, z)
	return h
static func height(x: float, z: float) -> float:
	if x > RV0 and x < RV1:
		return BED
	return ground(x, z)
const PLACES := {
	"sanjo": ["산조 대교", Vector3(-24, 0, -90)], "hana": ["하나미코지", Vector3(72, 0, 34)],
	"tosa": ["도사 번저", Vector3(-131, 0, -34)], "tower": ["야사카 탑", Vector3(190, 9, 84)],
	"shrine": ["야사카 신사", Vector3(158, 2.4, 0)], "ikeda": ["이케다야", Vector3(-128, 0, -87.5)],
	"mibu": ["신센구미 둔소", Vector3(97, 0, -67)], "shijo": ["시조 대교", Vector3(-24, 0, 0)], "south": ["남쪽 거리", Vector3(22, 0, 112)], "shop": ["등롱 가게", Vector3(74.4, 0, 30)], "dojo": ["옛 도장 터", Vector3(-138, 0, 116)]}
