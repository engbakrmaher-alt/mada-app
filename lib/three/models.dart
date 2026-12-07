import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'engine.dart';

// =====================================================================
// 🎨 مجسّمات مدى: أثاث، حيوانات، كواكب، مدينة، أجسام، وشخصيات
// كلها مبنية من أشكال أساسية بألوان عصرية ناعمة (low-poly)
// =====================================================================

class Pal {
  static const wood = Color(0xFFC98B5B), woodDark = Color(0xFF8E5B3A), cream = Color(0xFFFFF3E0), pink = Color(0xFFFF8FB8), lilac = Color(0xFFB79CFF);
  static const sky = Color(0xFF8FD3FF), mint = Color(0xFF7FE0C0), teal = Color(0xFF14A3B8), gold = Color(0xFFFFC94D), coral = Color(0xFFFF7A6B);
  static const ink = Color(0xFF2A2340), white = Color(0xFFFFFFFF), grey = Color(0xFFB9B8C9), leaf = Color(0xFF5CC77A), leafDark = Color(0xFF3E9E5C);
  static const skin = Color(0xFFF2C29B), skinDark = Color(0xFFB9825E), navy = Color(0xFF3D4A8F), orange = Color(0xFFFF9F43), brown = Color(0xFF9C6B45);
}

Pose Function(double) bob(double amp, double speed, [double phase = 0]) => (t) => (V3(0, math.sin(t * speed + phase) * amp, 0), 0.0, 1.0);
Pose Function(double) spin(double speed) => (t) => (V3.zero, t * speed, 1.0);
Pose Function(double) breathe(double amp, double speed, [double phase = 0]) => (t) => (V3.zero, 0.0, 1 + math.sin(t * speed + phase) * amp);

// ------------------------------------------------------------------ 🏠 بيت مدى
Scene3 roomScene() {
  final parts = <Part3>[
    Part3('floor', box(7, 0.2, 7, const Color(0xFFF7E6D4), at: const V3(0, -0.1, 0)), pickable: false),
    Part3('wall', Mesh.merge([box(7, 4, 0.2, const Color(0xFFE9E2FF), at: const V3(0, 2, -3.5)), box(0.2, 4, 7, const Color(0xFFFFE8F1), at: const V3(-3.5, 2, 0))]), en: 'wall', ar: 'الجدار', pickable: false),
    Part3('bed', Mesh.merge([
      box(2.2, 0.45, 3, Pal.woodDark, at: const V3(0, 0.25, 0)),
      box(2.1, 0.35, 2.9, Pal.white, at: const V3(0, 0.6, 0)),
      box(2.1, 0.12, 1.9, Pal.lilac, at: const V3(0, 0.82, 0.5)),
      box(0.9, 0.25, 0.5, Pal.cream, at: const V3(-0.5, 0.9, -1.1)),
      box(0.9, 0.25, 0.5, Pal.cream, at: const V3(0.5, 0.9, -1.1)),
      box(2.2, 1.2, 0.15, Pal.woodDark, at: const V3(0, 0.9, -1.5)),
    ]), en: 'bed', ar: 'السرير', pos: const V3(-1.6, 0, -1.6)),
    Part3('wardrobe', Mesh.merge([
      box(1.4, 2.6, 0.8, Pal.wood, at: const V3(0, 1.3, 0)),
      box(0.04, 2.4, 0.02, Pal.woodDark, at: const V3(0, 1.3, 0.41)),
      box(0.08, 0.3, 0.06, Pal.gold, at: const V3(-0.12, 1.4, 0.43)),
      box(0.08, 0.3, 0.06, Pal.gold, at: const V3(0.12, 1.4, 0.43)),
    ]), en: 'wardrobe', ar: 'الخزانة', pos: const V3(2.6, 0, -2.9)),
    Part3('window', Mesh.merge([
      box(1.8, 1.4, 0.1, Pal.white, at: V3.zero),
      box(1.6, 1.2, 0.12, Pal.sky, at: V3.zero, glow: true),
      box(0.06, 1.2, 0.14, Pal.white, at: V3.zero),
      box(1.6, 0.06, 0.14, Pal.white, at: V3.zero),
    ]), en: 'window', ar: 'النافذة', pos: const V3(0.8, 2.3, -3.35)),
    Part3('table', Mesh.merge([
      box(1.6, 0.12, 1, Pal.wood, at: const V3(0, 0.9, 0)),
      for (final (x, z) in const [(-0.7, -0.4), (0.7, -0.4), (-0.7, 0.4), (0.7, 0.4)]) box(0.1, 0.85, 0.1, Pal.woodDark, at: V3(x, 0.43, z)),
    ]), en: 'table', ar: 'الطاولة', pos: const V3(1.4, 0, 0.6)),
    Part3('chair', Mesh.merge([
      box(0.7, 0.1, 0.7, Pal.coral, at: const V3(0, 0.55, 0)),
      box(0.7, 0.8, 0.1, Pal.coral, at: const V3(0, 0.95, -0.32)),
      for (final (x, z) in const [(-0.3, -0.3), (0.3, -0.3), (-0.3, 0.3), (0.3, 0.3)]) box(0.07, 0.55, 0.07, Pal.woodDark, at: V3(x, 0.27, z)),
    ]), en: 'chair', ar: 'الكرسي', pos: const V3(1.4, 0, 1.6), ry: math.pi),
    Part3('lamp', Mesh.merge([
      cylinder(0.25, 0.08, Pal.ink, at: const V3(0, 0.04, 0)),
      cylinder(0.04, 1.6, Pal.ink, at: const V3(0, 0.85, 0)),
      cone(0.45, 0.5, Pal.gold, at: const V3(0, 1.75, 0), glow: true),
    ]), en: 'lamp', ar: 'المصباح', pos: const V3(-3, 0, 0.6), anim: (t) => (V3.zero, math.sin(t) * 0.1, 1.0)),
    Part3('plant', Mesh.merge([
      cylinder(0.3, 0.5, Pal.coral, at: const V3(0, 0.25, 0), r2: 0.36),
      sphere(0.45, Pal.leaf, at: const V3(0, 0.85, 0)),
      sphere(0.3, Pal.leafDark, at: const V3(0.25, 1.15, 0.1)),
      sphere(0.28, Pal.leaf, at: const V3(-0.2, 1.2, -0.1)),
    ]), en: 'plant', ar: 'النبتة', pos: const V3(3, 0, 2.6), anim: breathe(0.03, 2)),
    Part3('rug', ring(0, 1.3, const Color(0xFFFFB4D0), at: const V3(0, 0.02, 0)), en: 'rug', ar: 'السجادة', pos: const V3(0, 0, 1.4)),
    Part3('books', Mesh.merge([
      box(1.6, 0.08, 0.5, Pal.wood, at: const V3(0, 0, 0)),
      for (var i = 0; i < 6; i++) box(0.18, 0.55 + (i % 3) * 0.08, 0.4, [Pal.coral, Pal.teal, Pal.gold, Pal.lilac, Pal.mint, Pal.pink][i], at: V3(-0.6 + i * 0.24, 0.32, 0)),
    ]), en: 'books', ar: 'الكتب', pos: const V3(-3.2, 2.2, -1.2), ry: math.pi / 2),
    Part3('clock', Mesh.merge([
      cylinder(0.4, 0.08, Pal.white, at: V3.zero, seg: 18),
      box(0.04, 0.3, 0.04, Pal.ink, at: const V3(0, 0.05, 0.13)),
    ]), en: 'clock', ar: 'الساعة', pos: const V3(-1.5, 3.1, -3.35), anim: (t) => (V3.zero, 0.0, 1.0)),
    Part3('ball', sphere(0.3, Pal.orange), en: 'ball', ar: 'الكرة', pos: const V3(0.3, 0.3, 2.2), anim: (t) => (V3(0, (math.sin(t * 3)).abs() * 0.5, 0), t, 1.0)),
    Part3('teddy', Mesh.merge([
      sphere(0.35, Pal.brown, at: const V3(0, 0.35, 0)),
      sphere(0.25, Pal.brown, at: const V3(0, 0.85, 0)),
      sphere(0.09, Pal.brown, at: const V3(-0.17, 1.05, 0)),
      sphere(0.09, Pal.brown, at: const V3(0.17, 1.05, 0)),
      sphere(0.06, Pal.ink, at: const V3(-0.08, 0.9, 0.22)),
      sphere(0.06, Pal.ink, at: const V3(0.08, 0.9, 0.22)),
    ]), en: 'teddy bear', ar: 'الدبدوب', pos: const V3(-1.2, 0.95, -0.6), anim: breathe(0.04, 2.5)),
  ];
  // الساعة ملصقة على الجدار: نديرها لتواجه الغرفة
  final fixed = [
    for (final p in parts)
      p.id == 'clock' ? Part3(p.id, p.mesh.transform(rx: math.pi / 2), en: p.en, ar: p.ar, pos: p.pos) : p,
  ];
  return Scene3(fixed, sky: const [Color(0xFFFFE3F1), Color(0xFFE6E0FF)], camDist: 11, camHeight: 1.2);
}

// ------------------------------------------------------------------ 🦁 الحيوانات
Mesh _legs(Color c, double w, double d, double h) => Mesh.merge([
      for (final (x, z) in [(-w, -d), (w, -d), (-w, d), (w, d)]) cylinder(0.11, h, c, at: V3(x, h / 2, z), seg: 8),
    ]);

Mesh _eyes(double y, double z, double gap, {double r = 0.07}) => Mesh.merge([
      sphere(r, Pal.white, at: V3(-gap, y, z), seg: 8, rings: 6),
      sphere(r, Pal.white, at: V3(gap, y, z), seg: 8, rings: 6),
      sphere(r * 0.55, Pal.ink, at: V3(-gap, y, z + r * 0.6), seg: 8, rings: 6),
      sphere(r * 0.55, Pal.ink, at: V3(gap, y, z + r * 0.6), seg: 8, rings: 6),
    ]);

Mesh animalMesh(String kind) {
  switch (kind) {
    case 'lion':
      return Mesh.merge([
        sphere(0.75, Pal.gold, at: const V3(0, 1.05, 0), scale: const V3(1, 0.8, 1.35)),
        _legs(Pal.gold, 0.4, 0.6, 0.7),
        for (var i = 0; i < 10; i++)
          cone(0.22, 0.5, Pal.orange).transform(rz: i * 0.628 - math.pi / 2, move: V3(math.cos(i * 0.628) * 0.55, 1.75 + math.sin(i * 0.628) * 0.55, 0.85)),
        sphere(0.5, Pal.gold, at: const V3(0, 1.75, 1.05)),
        sphere(0.2, const Color(0xFFFFE2A8), at: const V3(0, 1.62, 1.45)),
        sphere(0.07, Pal.ink, at: const V3(0, 1.7, 1.6)),
        _eyes(1.88, 1.42, 0.18),
        cylinder(0.05, 0.9, Pal.gold).transform(rx: 0.9, move: const V3(0, 1.2, -1.2)),
      ]);
    case 'elephant':
      return Mesh.merge([
        sphere(1, const Color(0xFFA6A9C8), at: const V3(0, 1.5, 0), scale: const V3(1, 0.85, 1.3)),
        _legs(const Color(0xFFA6A9C8), 0.5, 0.7, 1.0),
        sphere(0.62, const Color(0xFFA6A9C8), at: const V3(0, 2.1, 1.25)),
        cylinder(0.18, 1.2, const Color(0xFFA6A9C8), r2: 0.12, seg: 8).transform(rx: 0.35, move: const V3(0, 1.45, 1.75)),
        sphere(0.5, const Color(0xFFC5C8E6), at: const V3(-0.65, 2.15, 1.1), scale: const V3(0.25, 1, 1)),
        sphere(0.5, const Color(0xFFC5C8E6), at: const V3(0.65, 2.15, 1.1), scale: const V3(0.25, 1, 1)),
        _eyes(2.3, 1.75, 0.25),
      ]);
    case 'giraffe':
      return Mesh.merge([
        sphere(0.7, Pal.gold, at: const V3(0, 1.6, 0), scale: const V3(0.9, 0.8, 1.3)),
        _legs(Pal.gold, 0.35, 0.55, 1.3),
        cylinder(0.2, 1.8, Pal.gold, at: const V3(0, 2.7, 0.75), seg: 8),
        sphere(0.35, Pal.gold, at: const V3(0, 3.65, 0.95), scale: const V3(0.9, 0.9, 1.3)),
        cylinder(0.05, 0.3, Pal.brown, at: const V3(-0.12, 4.0, 0.85)),
        cylinder(0.05, 0.3, Pal.brown, at: const V3(0.12, 4.0, 0.85)),
        for (var i = 0; i < 7; i++) sphere(0.13, Pal.brown, at: V3(math.cos(i * 0.9) * 0.6, 1.75 + (i % 3) * 0.12, math.sin(i * 0.9) * 0.7), seg: 8, rings: 5),
        _eyes(3.72, 1.25, 0.15),
      ]);
    case 'penguin':
      return Mesh.merge([
        sphere(0.6, Pal.ink, at: const V3(0, 0.85, 0), scale: const V3(1, 1.35, 0.95)),
        sphere(0.5, Pal.white, at: const V3(0, 0.8, 0.22), scale: const V3(0.85, 1.2, 0.8)),
        sphere(0.38, Pal.ink, at: const V3(0, 1.85, 0.05)),
        cone(0.12, 0.3, Pal.orange).transform(rx: math.pi / 2, move: const V3(0, 1.8, 0.45)),
        _eyes(1.95, 0.33, 0.14),
        sphere(0.18, Pal.orange, at: const V3(-0.25, 0.08, 0.2), scale: const V3(1, 0.3, 1.4)),
        sphere(0.18, Pal.orange, at: const V3(0.25, 0.08, 0.2), scale: const V3(1, 0.3, 1.4)),
      ]);
    case 'fish':
      return Mesh.merge([
        sphere(0.6, Pal.coral, at: const V3(0, 1, 0), scale: const V3(0.6, 0.8, 1.3)),
        cone(0.45, 0.6, Pal.orange).transform(rx: -math.pi / 2, move: const V3(0, 1, -0.95)),
        _eyes(1.15, 0.55, 0.22, r: 0.1),
      ]);
    case 'cat':
      return Mesh.merge([
        sphere(0.55, Pal.orange, at: const V3(0, 0.7, 0), scale: const V3(0.9, 0.8, 1.3)),
        _legs(Pal.orange, 0.28, 0.45, 0.45),
        sphere(0.42, Pal.orange, at: const V3(0, 1.35, 0.6)),
        cone(0.13, 0.3, Pal.orange, at: const V3(-0.22, 1.75, 0.55)),
        cone(0.13, 0.3, Pal.orange, at: const V3(0.22, 1.75, 0.55)),
        _eyes(1.42, 0.95, 0.15),
        cylinder(0.05, 0.9, Pal.orange, at: const V3(0, 1.0, -0.8)),
      ]);
    case 'frog':
      return Mesh.merge([
        sphere(0.6, Pal.leaf, at: const V3(0, 0.55, 0), scale: const V3(1.2, 0.8, 1)),
        sphere(0.2, Pal.leaf, at: const V3(-0.35, 1.0, 0.35)),
        sphere(0.2, Pal.leaf, at: const V3(0.35, 1.0, 0.35)),
        _eyes(1.05, 0.48, 0.35, r: 0.1),
        sphere(0.25, Pal.leafDark, at: const V3(-0.6, 0.2, 0.4), scale: const V3(1, 0.4, 1.4)),
        sphere(0.25, Pal.leafDark, at: const V3(0.6, 0.2, 0.4), scale: const V3(1, 0.4, 1.4)),
      ]);
    case 'bird':
      return Mesh.merge([
        sphere(0.45, Pal.sky, at: const V3(0, 1.3, 0), scale: const V3(0.9, 0.9, 1.2)),
        sphere(0.3, Pal.sky, at: const V3(0, 1.75, 0.35)),
        cone(0.09, 0.25, Pal.gold).transform(rx: math.pi / 2, move: const V3(0, 1.72, 0.7)),
        sphere(0.35, const Color(0xFF5DB2F0), at: const V3(-0.45, 1.35, 0), scale: const V3(0.2, 0.6, 1)),
        sphere(0.35, const Color(0xFF5DB2F0), at: const V3(0.45, 1.35, 0), scale: const V3(0.2, 0.6, 1)),
        _eyes(1.85, 0.6, 0.12),
        cylinder(0.04, 0.8, Pal.brown, at: const V3(0, 0.45, 0)),
      ]);
    case 'bear':
    default:
      return Mesh.merge([
        sphere(0.8, Pal.brown, at: const V3(0, 1.1, 0), scale: const V3(1, 1.05, 0.9)),
        _legs(Pal.brown, 0.4, 0.35, 0.5),
        sphere(0.5, Pal.brown, at: const V3(0, 2.1, 0.2)),
        sphere(0.15, Pal.brown, at: const V3(-0.38, 2.5, 0.15)),
        sphere(0.15, Pal.brown, at: const V3(0.38, 2.5, 0.15)),
        sphere(0.2, const Color(0xFFE3C29B), at: const V3(0, 2.0, 0.62)),
        sphere(0.06, Pal.ink, at: const V3(0, 2.05, 0.8)),
        _eyes(2.22, 0.6, 0.17),
      ]);
  }
}

const zooAnimals = [
  ('lion', '🦁', 'lion', 'الأسد', 'roars'),
  ('elephant', '🐘', 'elephant', 'الفيل', 'trumpets'),
  ('giraffe', '🦒', 'giraffe', 'الزرافة', 'eats leaves from tall trees'),
  ('penguin', '🐧', 'penguin', 'البطريق', 'swims in icy water'),
  ('bear', '🐻', 'bear', 'الدب', 'loves honey'),
  ('cat', '🐱', 'cat', 'القطة', 'says meow'),
  ('frog', '🐸', 'frog', 'الضفدع', 'jumps and says ribbit'),
  ('bird', '🐦', 'bird', 'العصفور', 'sings in the morning'),
  ('fish', '🐟', 'fish', 'السمكة', 'swims in the sea'),
];

Scene3 zooScene() {
  final n = zooAnimals.length;
  final parts = <Part3>[
    for (final (i, a) in zooAnimals.indexed)
      Part3(a.$1, animalMesh(a.$1).transform(scale: const V3(0.75, 0.75, 0.75)),
          en: a.$3, ar: a.$4, pos: V3(math.cos(i * 2 * math.pi / n) * 4.2, 0, math.sin(i * 2 * math.pi / n) * 4.2), ry: -i * 2 * math.pi / n - math.pi / 2,
          anim: (t) => (V3(0, (math.sin(t * 2 + i)).abs() * 0.12, 0), math.sin(t * 0.8 + i) * 0.25, 1.0)),
    Part3('tree1', Mesh.merge([cylinder(0.2, 1.6, Pal.brown, at: const V3(0, 0.8, 0)), cone(1, 1.8, Pal.leafDark, at: const V3(0, 2.3, 0)), cone(0.8, 1.4, Pal.leaf, at: const V3(0, 3.1, 0))]), pos: const V3(0, 0, 0), pickable: false, anim: breathe(0.02, 1.5)),
    Part3('pond', ring(0, 1.1, const Color(0xFF7ED0F5), at: const V3(0, 0.02, 0)), pos: const V3(1.6, 0, 1.4), pickable: false),
  ];
  return Scene3(parts, sky: const [Color(0xFFC9F0FF), Color(0xFFFFF4D6)], ground: const Color(0xFF9EE29A), groundR: 6.2, camDist: 13, camHeight: 1);
}

// ------------------------------------------------------------------ 🪐 الكواكب
const planets = [
  ('mercury', 'Mercury', 'عطارد', 0.25, Color(0xFFB0A8A0), 1.9),
  ('venus', 'Venus', 'الزهرة', 0.35, Color(0xFFF2C27A), 2.6),
  ('earth', 'Earth', 'الأرض', 0.4, Color(0xFF4FA3F7), 3.4),
  ('mars', 'Mars', 'المريخ', 0.3, Color(0xFFE0674A), 4.2),
  ('jupiter', 'Jupiter', 'المشتري', 0.75, Color(0xFFE3B98A), 5.4),
  ('saturn', 'Saturn', 'زحل', 0.6, Color(0xFFF0D79A), 6.8),
];

Scene3 spaceScene() {
  final parts = <Part3>[
    Part3('sun', sphere(1.1, const Color(0xFFFFC23D), seg: 16, rings: 10, glow: true), en: 'the Sun', ar: 'الشمس', pos: const V3(0, 1.2, 0), anim: breathe(0.04, 2)),
    for (final (i, p) in planets.indexed)
      Part3(
        p.$1,
        Mesh.merge([
          sphere(p.$4, p.$5, seg: 14, rings: 9),
          if (p.$1 == 'earth') sphere(p.$4 * 1.02, const Color(0xFF5CC77A), seg: 6, rings: 4, scale: const V3(1, 0.5, 0.6)),
          if (p.$1 == 'saturn') ring(p.$4 * 1.3, p.$4 * 2, const Color(0xFFE8C98A)).transform(rx: 0.35),
          if (p.$1 == 'jupiter') ring(p.$4 * 0.98, p.$4 * 1.01, const Color(0xFFC98B5B)).transform(),
        ]),
        en: p.$2,
        ar: p.$3,
        anim: (t) {
          final a = t * (0.6 / (i + 1)) + i * 1.3;
          return (V3(math.cos(a) * p.$6, 1.2, math.sin(a) * p.$6), t * 0.8, 1.0);
        },
      ),
    for (final (i, p) in planets.indexed)
      Part3('orbit$i', ring(p.$6 - 0.01, p.$6 + 0.01, Colors.white.withValues(alpha: 0.4), seg: 48), pos: const V3(0, 1.2, 0), pickable: false),
    Part3('moon', sphere(0.12, const Color(0xFFE8E8F0)), en: 'the Moon', ar: 'القمر', anim: (t) {
      final a = t * 0.3 + 2 * 1.3;
      final e = V3(math.cos(a) * 3.4, 1.2, math.sin(a) * 3.4);
      return (e + V3(math.cos(t * 2) * 0.7, 0.1, math.sin(t * 2) * 0.7), 0.0, 1.0);
    }),
  ];
  return Scene3(parts, sky: const [Color(0xFF1B1446), Color(0xFF4B2C8A)], camDist: 15, camHeight: 1.2);
}

// ------------------------------------------------------------------ 🧍 الجسم والشخصيات
class Look {
  final Color skin, shirt, pants, hair, accent;
  final bool longHair, cap;
  const Look({this.skin = Pal.skin, this.shirt = Pal.teal, this.pants = Pal.navy, this.hair = Pal.ink, this.accent = Pal.gold, this.longHair = false, this.cap = false});
}

const looks = {
  'suhail': Look(shirt: Color(0xFFFF7A6B), pants: Color(0xFF3D4A8F), hair: Color(0xFF3A2A20), accent: Color(0xFFFFC94D)),
  'emma': Look(shirt: Color(0xFFFF9F43), pants: Color(0xFF5B5BD6), hair: Color(0xFFC0702E), longHair: true),
  'lee': Look(shirt: Color(0xFF3D7BFF), pants: Color(0xFF2A2340), hair: Color(0xFF1E1E1E)),
  'sara': Look(shirt: Color(0xFFFFFFFF), pants: Color(0xFF14A3B8), hair: Color(0xFF2B1B14), longHair: true),
  'leo': Look(shirt: Color(0xFF22B07D), pants: Color(0xFF3D4A8F), hair: Color(0xFFE0A84A), cap: true),
  'nova': Look(shirt: Color(0xFFE6E9F5), pants: Color(0xFFE6E9F5), hair: Color(0xFF2A2340), accent: Color(0xFFFF7A6B)),
  'joe': Look(skin: Color(0xFFE8B58E), shirt: Color(0xFF8B5E3C), pants: Color(0xFF4A4A5C), hair: Color(0xFFE8E8F0)),
};

/// شخصية كاملة بأجزاء قابلة للّمس (للجسم) وحركة تنفّس ورمش وكلام وتلويح
List<Part3> humanParts(Look l, {V3 at = V3.zero, double ry = 0, String prefix = '', double Function()? talk, bool wave = true, bool labels = true}) {
  String id(String s) => '$prefix$s';
  double tk() => talk?.call() ?? 0;
  Pose breath(double t) => (V3(0, math.sin(t * 2) * 0.03, 0), 0.0, 1.0);
  Part3 p(String key, Mesh m, String en, String ar, {bool still = false, Mesh Function(double t)? meshAt}) =>
      Part3(id(key), m, en: labels ? en : '', ar: labels ? ar : '', pos: at, ry: ry, anim: still ? null : breath, meshAt: meshAt);
  final armR = Mesh.merge([cylinder(0.15, 1.3, l.shirt, at: const V3(0, -0.65, 0), seg: 8), sphere(0.17, l.skin, at: const V3(0, -1.35, 0))]);
  final eyes = _eyes(3.65, 0.52, 0.22, r: 0.12);
  final mouth = sphere(0.16, const Color(0xFFC2425A), seg: 10, rings: 6, scale: const V3(1.3, 0.35, 0.5));
  return [
    p('legs', Mesh.merge([cylinder(0.2, 1.3, l.pants, at: const V3(-0.25, 0.65, 0), seg: 10), cylinder(0.2, 1.3, l.pants, at: const V3(0.25, 0.65, 0), seg: 10)]), 'legs', 'الساقان', still: true),
    p('feet', Mesh.merge([box(0.36, 0.2, 0.6, Pal.ink, at: const V3(-0.25, 0.1, 0.1)), box(0.36, 0.2, 0.6, Pal.ink, at: const V3(0.25, 0.1, 0.1))]), 'feet', 'القدمان', still: true),
    p('body', Mesh.merge([
      cylinder(0.62, 1.5, l.shirt, at: const V3(0, 2.05, 0), r2: 0.55, seg: 14),
      sphere(0.15, l.accent, at: const V3(0.25, 2.4, 0.55), seg: 8, rings: 6),
    ]), 'chest', 'الصدر'),
    p('armL', Mesh.merge([cylinder(0.15, 1.3, l.shirt, at: const V3(-0.8, 2.05, 0), seg: 8), sphere(0.17, l.skin, at: const V3(-0.8, 1.35, 0))]), 'arm', 'الذراع'),
    // الذراع اليمنى تدور حول الكتف (تلويح)
    p('armR', armR, 'hand', 'اليد', meshAt: (t) {
      final a = wave ? math.pi - 0.5 + math.sin(t * 5) * 0.4 : 0.12;
      return armR.transform(rz: a, move: const V3(0.8, 2.7, 0));
    }),
    p('neck', cylinder(0.18, 0.3, l.skin, at: const V3(0, 2.95, 0), seg: 8), 'neck', 'الرقبة'),
    p('head', sphere(0.62, l.skin, at: const V3(0, 3.55, 0), seg: 16, rings: 10), 'head', 'الرأس'),
    p('hair', Mesh.merge([
      sphere(0.66, l.hair, at: const V3(0, 3.75, -0.08), seg: 14, rings: 7, scale: const V3(1, 0.75, 1)),
      if (l.longHair) cylinder(0.6, 1.0, l.hair, at: const V3(0, 3.2, -0.25), seg: 12),
      if (l.cap) Mesh.merge([cylinder(0.66, 0.3, l.accent, at: const V3(0, 4.0, 0), seg: 14), box(0.7, 0.06, 0.5, l.accent, at: const V3(0, 3.88, 0.6))]),
    ]), 'hair', 'الشعر'),
    p('ears', Mesh.merge([sphere(0.13, l.skin, at: const V3(-0.62, 3.55, 0)), sphere(0.13, l.skin, at: const V3(0.62, 3.55, 0))]), 'ears', 'الأذنان'),
    // العينان ترمشان كل ٤ ثوانٍ
    p('eyes', eyes, 'eyes', 'العينان', meshAt: (t) {
      if ((t % 4) > 0.14) return eyes;
      return eyes.transform(move: const V3(0, 3.65, 0), scale: const V3(1, 0.12, 1)).transform(move: const V3(0, -3.65 * 0.12, 0));
    }),
    p('nose', sphere(0.08, l.skin, at: const V3(0, 3.48, 0.62)), 'nose', 'الأنف'),
    // الفم ينفتح مع الكلام
    p('mouth', mouth, 'mouth', 'الفم', meshAt: (t) {
      final o = tk();
      final sy = o > 0 ? 1 + (math.sin(t * 16)).abs() * 2.4 * o : 1.0;
      return mouth.transform(scale: V3(1, sy, 1), move: const V3(0, 3.27, 0.56));
    }),
  ];
}

Scene3 bodyScene({double Function()? talk}) => Scene3(
      humanParts(looks['suhail']!, talk: talk, wave: false),
      sky: const [Color(0xFFE0F7F1), Color(0xFFF1E9FF)],
      ground: const Color(0xFFDCD3FF),
      groundR: 2.6,
      camDist: 9,
      camHeight: 2.2,
    );

Scene3 suhailScene({double Function()? talk, bool wave = true}) => Scene3(
      humanParts(looks['suhail']!, talk: talk, wave: wave, labels: false),
      sky: const [Color(0xFFFFE3F1), Color(0xFFE6E0FF)],
      ground: const Color(0xFFFFD6E8),
      groundR: 2.2,
      camDist: 8.5,
      camHeight: 2.4,
    );

/// وجه قريب لمكالمة الفيديو
Scene3 faceScene(Look l, {double Function()? talk}) => Scene3(
      humanParts(l, talk: talk, wave: false, labels: false),
      sky: const [Color(0xFF2A2340), Color(0xFF5B3FA8)],
      camDist: 3.6,
      camHeight: 3.4,
    );

// ------------------------------------------------------------------ 🏙️ مدينة الاتجاهات
const cityPlaces = [
  ('bank', '🏦', 'the bank', 'البنك', Color(0xFF8FB8FF)),
  ('hospital', '🏥', 'the hospital', 'المستشفى', Color(0xFFFFFFFF)),
  ('cafe', '☕', 'the café', 'المقهى', Color(0xFFFFB37A)),
  ('school', '🏫', 'the school', 'المدرسة', Color(0xFFFFE07A)),
  ('market', '🏪', 'the supermarket', 'السوبرماركت', Color(0xFF9EE29A)),
  ('museum', '🏛️', 'the museum', 'المتحف', Color(0xFFE6DCC8)),
  ('station', '🚉', 'the station', 'المحطة', Color(0xFFB79CFF)),
  ('pharmacy', '💊', 'the pharmacy', 'الصيدلية', Color(0xFF7FE0C0)),
  ('library', '📚', 'the library', 'المكتبة', Color(0xFFFF9FC4)),
  ('park', '🌳', 'the park', 'الحديقة', Color(0xFF5CC77A)),
];

/// خريطة ٥×٥: كل مبنى في خانة، والطرق بينها. المتعلّم يبدأ في (2,4)
Scene3 cityScene(Map<(int, int), int> grid, {String? me}) {
  const s = 2.2;
  V3 at((int, int) c) => V3((c.$1 - 2) * s, 0, (c.$2 - 2) * s);
  final parts = <Part3>[
    Part3('roads', Mesh.merge([
      for (var i = 0; i < 5; i++) box(11, 0.04, 0.5, const Color(0xFF6E7387), at: V3(0, 0.02, (i - 2) * s + s / 2)),
      for (var i = 0; i < 5; i++) box(0.5, 0.04, 11, const Color(0xFF6E7387), at: V3((i - 2) * s + s / 2, 0.02, 0)),
    ]), pickable: false),
    for (final e in grid.entries)
      Part3(
        'b${e.key.$1}_${e.key.$2}',
        e.value == 9
            ? Mesh.merge([cylinder(0.12, 0.8, Pal.brown, at: const V3(0, 0.4, 0)), sphere(0.6, Pal.leaf, at: const V3(0, 1.1, 0))])
            : Mesh.merge([
                box(1.4, 1.2 + (e.value % 4) * 0.4, 1.4, cityPlaces[e.value].$5, at: V3(0, (1.2 + (e.value % 4) * 0.4) / 2, 0)),
                box(1.5, 0.12, 1.5, Pal.ink, at: V3(0, 1.2 + (e.value % 4) * 0.4, 0)),
                box(0.4, 0.6, 0.05, Pal.navy, at: const V3(0, 0.3, 0.72)),
                for (var w = 0; w < 2; w++) box(0.3, 0.25, 0.05, const Color(0xFF9FE3FF), at: V3(-0.35 + w * 0.7, 0.85, 0.72), glow: true),
              ]),
        en: cityPlaces[e.value].$3,
        ar: cityPlaces[e.value].$4,
        pos: at(e.key),
      ),
    Part3('me', Mesh.merge([cylinder(0.25, 0.7, Pal.coral, at: const V3(0, 0.35, 0)), sphere(0.25, Pal.skin, at: const V3(0, 0.9, 0)), cone(0.2, 0.4, Pal.gold).transform(rx: math.pi / 2, move: const V3(0, 0.6, 0.45))]),
        pos: at((2, 4)) + const V3(0, 0, 0.9), pickable: false, anim: bob(0.08, 4)),
  ];
  return Scene3(parts,
      boards: [
        for (final e in grid.entries)
          Billboard('b${e.key.$1}_${e.key.$2}', cityPlaces[e.value].$2, at(e.key) + V3(0, 2.4 + (e.value % 4) * 0.4, 0), size: 0.9, bob: (t) => math.sin(t * 2 + e.value) * 0.1),
      ],
      sky: const [Color(0xFFCFE7FF), Color(0xFFFFE6D6)],
      ground: const Color(0xFFB8E0A8),
      groundR: 7.5,
      camDist: 15,
      camHeight: 0);
}
