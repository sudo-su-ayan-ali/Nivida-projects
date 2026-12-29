import 'package:flutter/material.dart';

/// A 3D primitive in an AI-generated interactive educational scene.
class Ai3dObject {
  final String id;
  final String kind; // coil, magnet, sphere, box, cylinder, ring, arrow, field_lines, particle_flow
  final String label;
  final double x;
  final double y;
  final double z;
  final double scale;
  final Color color;
  final String motion; // static, oscillate_x, orbit, pulse, flow

  const Ai3dObject({
    required this.id,
    required this.kind,
    required this.label,
    required this.x,
    required this.y,
    required this.z,
    this.scale = 1.0,
    this.color = const Color(0xFF6366F1),
    this.motion = 'static',
  });

  factory Ai3dObject.fromJson(Map<String, dynamic> json) {
    return Ai3dObject(
      id: (json['id'] ?? 'obj').toString(),
      kind: (json['kind'] ?? 'sphere').toString(),
      label: (json['label'] ?? '').toString(),
      x: (json['x'] as num?)?.toDouble() ?? 0.0,
      y: (json['y'] as num?)?.toDouble() ?? 0.0,
      z: (json['z'] as num?)?.toDouble() ?? 0.0,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      color: _parseColor(json['color']?.toString()),
      motion: (json['motion'] ?? 'static').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'label': label,
        'x': x,
        'y': y,
        'z': z,
        'scale': scale,
        'color': '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
        'motion': motion,
      };

  static Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return const Color(0xFF6366F1);
    final clean = hex.replaceFirst('#', '');
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    }
    return const Color(0xFF6366F1);
  }
}

/// A single step in the step-by-step interactive explanation.
class Ai3dStep {
  final int stepNumber;
  final String title;
  final String description;
  final String highlightId;
  final double primaryParamValue;
  final double secondaryParamValue;

  const Ai3dStep({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.highlightId,
    required this.primaryParamValue,
    required this.secondaryParamValue,
  });

  factory Ai3dStep.fromJson(Map<String, dynamic> json, int index) {
    return Ai3dStep(
      stepNumber: (json['stepNumber'] as num?)?.toInt() ?? (index + 1),
      title: (json['title'] ?? 'Step ${index + 1}').toString(),
      description: (json['description'] ?? '').toString(),
      highlightId: (json['highlightId'] ?? '').toString(),
      primaryParamValue: (json['primaryParamValue'] as num?)?.toDouble() ?? 1.0,
      secondaryParamValue:
          (json['secondaryParamValue'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'stepNumber': stepNumber,
        'title': title,
        'description': description,
        'highlightId': highlightId,
        'primaryParamValue': primaryParamValue,
        'secondaryParamValue': secondaryParamValue,
      };
}

/// Complete AI-generated interactive 3D educational model.
class Ai3dModel {
  final String id;
  final String courseCode;
  final String title;
  final String topic;
  final String prompt;
  final String summary;
  final String preset;
  final String primaryParamLabel;
  final double primaryParamMin;
  final double primaryParamMax;
  final double primaryParamDefault;
  final String secondaryParamLabel;
  final double secondaryParamMin;
  final double secondaryParamMax;
  final double secondaryParamDefault;
  final String formula;
  final List<Ai3dObject> objects;
  final List<Ai3dStep> steps;
  final String source; // ai_generated | smart_template
  final String createdAt;

  const Ai3dModel({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.topic,
    required this.prompt,
    required this.summary,
    required this.preset,
    required this.primaryParamLabel,
    required this.primaryParamMin,
    required this.primaryParamMax,
    required this.primaryParamDefault,
    required this.secondaryParamLabel,
    required this.secondaryParamMin,
    required this.secondaryParamMax,
    required this.secondaryParamDefault,
    required this.formula,
    required this.objects,
    required this.steps,
    this.source = 'ai_generated',
    this.createdAt = 'Just now',
  });

  factory Ai3dModel.fromSceneJson({
    required String id,
    required String courseCode,
    required String prompt,
    required Map<String, dynamic> sceneJson,
    String source = 'ai_generated',
    String createdAt = 'Just now',
  }) {
    final rawObjs = (sceneJson['objects'] as List?) ?? const [];
    final rawSteps = (sceneJson['steps'] as List?) ?? const [];
    return Ai3dModel(
      id: id,
      courseCode: courseCode,
      title: (sceneJson['title'] ?? 'Interactive 3D Model').toString(),
      topic: (sceneJson['topic'] ?? prompt).toString(),
      prompt: prompt,
      summary: (sceneJson['summary'] ??
              'Drag to orbit in 3D, adjust controls, and step through how it works.')
          .toString(),
      preset: (sceneJson['preset'] ?? 'custom_3d').toString(),
      primaryParamLabel:
          (sceneJson['primaryParamLabel'] ?? 'Intensity').toString(),
      primaryParamMin:
          (sceneJson['primaryParamMin'] as num?)?.toDouble() ?? 0.0,
      primaryParamMax:
          (sceneJson['primaryParamMax'] as num?)?.toDouble() ?? 10.0,
      primaryParamDefault:
          (sceneJson['primaryParamDefault'] as num?)?.toDouble() ?? 5.0,
      secondaryParamLabel:
          (sceneJson['secondaryParamLabel'] ?? 'Speed').toString(),
      secondaryParamMin:
          (sceneJson['secondaryParamMin'] as num?)?.toDouble() ?? 0.2,
      secondaryParamMax:
          (sceneJson['secondaryParamMax'] as num?)?.toDouble() ?? 3.0,
      secondaryParamDefault:
          (sceneJson['secondaryParamDefault'] as num?)?.toDouble() ?? 1.2,
      formula: (sceneJson['formula'] ?? 'Interactive 3D Simulation').toString(),
      objects: rawObjs
          .whereType<Map>()
          .map((e) => Ai3dObject.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      steps: rawSteps
          .whereType<Map>()
          .toList()
          .asMap()
          .entries
          .map((e) =>
              Ai3dStep.fromJson(Map<String, dynamic>.from(e.value), e.key))
          .toList(),
      source: source,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toSceneJson() => {
        'title': title,
        'topic': topic,
        'summary': summary,
        'preset': preset,
        'primaryParamLabel': primaryParamLabel,
        'primaryParamMin': primaryParamMin,
        'primaryParamMax': primaryParamMax,
        'primaryParamDefault': primaryParamDefault,
        'secondaryParamLabel': secondaryParamLabel,
        'secondaryParamMin': secondaryParamMin,
        'secondaryParamMax': secondaryParamMax,
        'secondaryParamDefault': secondaryParamDefault,
        'formula': formula,
        'objects': objects.map((o) => o.toJson()).toList(),
        'steps': steps.map((s) => s.toJson()).toList(),
      };

  /// Smart topic-aware 3D generator used when offline or as a fallback.
  factory Ai3dModel.fromPrompt({
    required String id,
    required String courseCode,
    required String prompt,
  }) {
    final lower = prompt.toLowerCase();

    if (lower.contains('induct') ||
        lower.contains('faraday') ||
        lower.contains('magnet') && lower.contains('coil')) {
      return Ai3dModel(
        id: id,
        courseCode: courseCode,
        title: 'Electromagnetic Induction (Faraday\'s Law)',
        topic: 'Electromagnetic Induction',
        prompt: prompt,
        summary:
            'Move the bar magnet through the copper solenoid coil to change magnetic flux and induce current step by step.',
        preset: 'electromagnetic_induction',
        primaryParamLabel: 'Magnet Position',
        primaryParamMin: -1.5,
        primaryParamMax: 1.5,
        primaryParamDefault: -0.4,
        secondaryParamLabel: 'Coil Turns (N)',
        secondaryParamMin: 3.0,
        secondaryParamMax: 12.0,
        secondaryParamDefault: 7.0,
        formula: 'ε = -N · (dΦ / dt)',
        source: 'smart_template',
        objects: const [
          Ai3dObject(
            id: 'coil',
            kind: 'coil',
            label: 'Copper Solenoid Coil',
            x: 0.4,
            y: 0.0,
            z: 0.0,
            scale: 1.15,
            color: Color(0xFFF59E0B),
            motion: 'static',
          ),
          Ai3dObject(
            id: 'magnet',
            kind: 'magnet',
            label: 'Bar Magnet (N / S)',
            x: -0.9,
            y: 0.0,
            z: 0.0,
            scale: 1.0,
            color: Color(0xFFEF4444),
            motion: 'oscillate_x',
          ),
          Ai3dObject(
            id: 'flux',
            kind: 'field_lines',
            label: 'Magnetic Flux (Φ)',
            x: -0.9,
            y: 0.0,
            z: 0.0,
            scale: 1.1,
            color: Color(0xFF38BDF8),
            motion: 'pulse',
          ),
          Ai3dObject(
            id: 'current',
            kind: 'particle_flow',
            label: 'Induced Current (I)',
            x: 0.4,
            y: 0.0,
            z: 0.0,
            scale: 1.0,
            color: Color(0xFF34D399),
            motion: 'flow',
          ),
          Ai3dObject(
            id: 'galvo',
            kind: 'box',
            label: 'Galvanometer',
            x: 0.4,
            y: 1.15,
            z: 0.0,
            scale: 0.75,
            color: Color(0xFF818CF8),
            motion: 'static',
          ),
        ],
        steps: const [
          Ai3dStep(
            stepNumber: 1,
            title: '1. Stationary Magnet — Zero Flux Change',
            description:
                'When the bar magnet sits outside the coil at rest, magnetic flux Φ through the coil is constant, so no current is induced (ε = 0).',
            highlightId: 'magnet',
            primaryParamValue: -1.3,
            secondaryParamValue: 7.0,
          ),
          Ai3dStep(
            stepNumber: 2,
            title: '2. Magnet Enters Coil — Increasing Flux',
            description:
                'Pushing the North pole into the solenoid increases magnetic flux. By Faraday\'s Law, the changing flux induces an EMF across the coil.',
            highlightId: 'flux',
            primaryParamValue: 0.1,
            secondaryParamValue: 7.0,
          ),
          Ai3dStep(
            stepNumber: 3,
            title: '3. Lenz\'s Law & Induced Current Flow',
            description:
                'Induced electrons flow through the copper windings to create an opposing magnetic field. More coil turns (N) amplify the induced voltage.',
            highlightId: 'current',
            primaryParamValue: 0.45,
            secondaryParamValue: 11.0,
          ),
          Ai3dStep(
            stepNumber: 4,
            title: '4. Magnet Pulled Out — Reversed Current',
            description:
                'Pulling the magnet away decreases flux through the coil, reversing the direction of the induced current and galvanometer deflection.',
            highlightId: 'galvo',
            primaryParamValue: -0.9,
            secondaryParamValue: 9.0,
          ),
        ],
      );
    }

    if (lower.contains('electromagnet') ||
        lower.contains('solenoid') ||
        lower.contains('ampere') ||
        lower.contains('current')) {
      return Ai3dModel(
        id: id,
        courseCode: courseCode,
        title: 'Electromagnetism & Solenoid Field',
        topic: 'Electromagnetism',
        prompt: prompt,
        summary:
            'Adjust electric current and coil windings to observe how moving charges generate a 3D magnetic field.',
        preset: 'electromagnetism',
        primaryParamLabel: 'Current (I)',
        primaryParamMin: 0.5,
        primaryParamMax: 10.0,
        primaryParamDefault: 5.0,
        secondaryParamLabel: 'Coil Turns (N)',
        secondaryParamMin: 4.0,
        secondaryParamMax: 12.0,
        secondaryParamDefault: 8.0,
        formula: 'B = μ₀ · n · I',
        source: 'smart_template',
        objects: const [
          Ai3dObject(
            id: 'core',
            kind: 'cylinder',
            label: 'Soft Iron Core',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 1.0,
            color: Color(0xFF94A3B8),
            motion: 'static',
          ),
          Ai3dObject(
            id: 'coil',
            kind: 'coil',
            label: 'Current-Carrying Coil',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 1.2,
            color: Color(0xFFF59E0B),
            motion: 'static',
          ),
          Ai3dObject(
            id: 'particles',
            kind: 'particle_flow',
            label: 'Electron Drift (I)',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 1.0,
            color: Color(0xFF34D399),
            motion: 'flow',
          ),
          Ai3dObject(
            id: 'field',
            kind: 'field_lines',
            label: '3D Magnetic Field (B)',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 1.25,
            color: Color(0xFF38BDF8),
            motion: 'pulse',
          ),
        ],
        steps: const [
          Ai3dStep(
            stepNumber: 1,
            title: '1. Current Enters Helical Windings',
            description:
                'DC current flows through the insulated copper turns wrapped around the soft iron core.',
            highlightId: 'particles',
            primaryParamValue: 3.0,
            secondaryParamValue: 6.0,
          ),
          Ai3dStep(
            stepNumber: 2,
            title: '2. Right-Hand Rule Field Alignment',
            description:
                'Each circular loop produces a magnetic field along the central axis, summing together inside the solenoid.',
            highlightId: 'coil',
            primaryParamValue: 6.0,
            secondaryParamValue: 8.0,
          ),
          Ai3dStep(
            stepNumber: 3,
            title: '3. Iron Core Amplifies Flux',
            description:
                'Magnetic domains in the soft iron core align with the coil field, forming strong North and South poles.',
            highlightId: 'core',
            primaryParamValue: 8.0,
            secondaryParamValue: 10.0,
          ),
          Ai3dStep(
            stepNumber: 4,
            title: '4. Scaling Strength with Current & Turns',
            description:
                'Increasing current I or winding density n proportionally strengthens magnetic flux density B = μ₀·n·I.',
            highlightId: 'field',
            primaryParamValue: 10.0,
            secondaryParamValue: 12.0,
          ),
        ],
      );
    }

    if (lower.contains('atom') ||
        lower.contains('orbit') ||
        lower.contains('quantum') ||
        lower.contains('electron') ||
        lower.contains('molecule')) {
      return Ai3dModel(
        id: id,
        courseCode: courseCode,
        title: '3D Atomic Orbital & Electron Shells',
        topic: 'Atomic Structure',
        prompt: prompt,
        summary:
            'Explore 3D electron orbits around the positively charged nucleus and inspect energy levels step by step.',
        preset: 'atomic',
        primaryParamLabel: 'Energy Level (n)',
        primaryParamMin: 1.0,
        primaryParamMax: 4.0,
        primaryParamDefault: 2.0,
        secondaryParamLabel: 'Orbital Speed',
        secondaryParamMin: 0.4,
        secondaryParamMax: 3.0,
        secondaryParamDefault: 1.3,
        formula: 'Eₙ = -13.6 / n² eV',
        source: 'smart_template',
        objects: const [
          Ai3dObject(
            id: 'nucleus',
            kind: 'sphere',
            label: 'Nucleus (Protons + Neutrons)',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 0.9,
            color: Color(0xFFF43F5E),
            motion: 'pulse',
          ),
          Ai3dObject(
            id: 'ring1',
            kind: 'ring',
            label: '1s Shell',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 1.0,
            color: Color(0xFF38BDF8),
            motion: 'orbit',
          ),
          Ai3dObject(
            id: 'ring2',
            kind: 'ring',
            label: '2p Orbital',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 1.45,
            color: Color(0xFFA78BFA),
            motion: 'orbit',
          ),
          Ai3dObject(
            id: 'electron',
            kind: 'particle_flow',
            label: 'Valence Electrons',
            x: 0.0,
            y: 0.0,
            z: 0.0,
            scale: 1.2,
            color: Color(0xFF34D399),
            motion: 'orbit',
          ),
        ],
        steps: const [
          Ai3dStep(
            stepNumber: 1,
            title: '1. Dense Positively Charged Nucleus',
            description:
                'Protons and neutrons cluster at the center, creating the electrostatic pull that binds electrons.',
            highlightId: 'nucleus',
            primaryParamValue: 1.0,
            secondaryParamValue: 1.0,
          ),
          Ai3dStep(
            stepNumber: 2,
            title: '2. Ground State Shell (n = 1)',
            description:
                'Inner electrons occupy the lowest-energy 1s shell closest to the nucleus.',
            highlightId: 'ring1',
            primaryParamValue: 1.5,
            secondaryParamValue: 1.5,
          ),
          Ai3dStep(
            stepNumber: 3,
            title: '3. Excited Outer Orbitals',
            description:
                'Absorbing a photon promotes electrons into higher-radius shells with quantized energy.',
            highlightId: 'ring2',
            primaryParamValue: 3.0,
            secondaryParamValue: 2.0,
          ),
        ],
      );
    }

    // General 3D interactive concept builder for any custom prompt
    final cleanTopic = prompt.trim().isEmpty ? 'Interactive 3D Concept' : prompt.trim();
    final shortTitle = cleanTopic.length > 48
        ? '${cleanTopic.substring(0, 45)}...'
        : cleanTopic;
    return Ai3dModel(
      id: id,
      courseCode: courseCode,
      title: shortTitle,
      topic: shortTitle,
      prompt: prompt,
      summary:
          'Interactive 3D model generated for "$shortTitle". Orbit with your mouse, adjust parameters, and step through each stage.',
      preset: 'custom_3d',
      primaryParamLabel: 'Drive Force / Input',
      primaryParamMin: 0.5,
      primaryParamMax: 10.0,
      primaryParamDefault: 5.0,
      secondaryParamLabel: 'System Rate',
      secondaryParamMin: 0.4,
      secondaryParamMax: 3.0,
      secondaryParamDefault: 1.2,
      formula: 'Output = f(Input, Rate)',
      source: 'smart_template',
      objects: const [
        Ai3dObject(
          id: 'core',
          kind: 'sphere',
          label: 'Primary System Core',
          x: 0.0,
          y: 0.0,
          z: 0.0,
          scale: 1.0,
          color: Color(0xFF818CF8),
          motion: 'pulse',
        ),
        Ai3dObject(
          id: 'orbit_ring',
          kind: 'ring',
          label: 'Interaction Boundary',
          x: 0.0,
          y: 0.0,
          z: 0.0,
          scale: 1.35,
          color: Color(0xFF38BDF8),
          motion: 'orbit',
        ),
        Ai3dObject(
          id: 'vector',
          kind: 'arrow',
          label: 'Active Vector',
          x: 0.85,
          y: 0.0,
          z: 0.0,
          scale: 1.0,
          color: Color(0xFFF59E0B),
          motion: 'oscillate_x',
        ),
        Ai3dObject(
          id: 'flow',
          kind: 'particle_flow',
          label: 'Energy / Signal Flow',
          x: 0.0,
          y: 0.0,
          z: 0.0,
          scale: 1.1,
          color: Color(0xFF34D399),
          motion: 'flow',
        ),
      ],
      steps: [
        Ai3dStep(
          stepNumber: 1,
          title: '1. Initial State & Components',
          description:
              'Observe the core system and boundary in 3D space. Drag with your mouse to inspect from all angles.',
          highlightId: 'core',
          primaryParamValue: 3.0,
          secondaryParamValue: 1.0,
        ),
        Ai3dStep(
          stepNumber: 2,
          title: '2. Applying Input Stimulus',
          description:
              'As the input parameter increases, the active vector drives change across the system.',
          highlightId: 'vector',
          primaryParamValue: 7.0,
          secondaryParamValue: 1.5,
        ),
        Ai3dStep(
          stepNumber: 3,
          title: '3. Dynamic Response & Equilibrium',
          description:
              'Particles and fields propagate continuously, demonstrating cause-and-effect in $shortTitle.',
          highlightId: 'flow',
          primaryParamValue: 9.0,
          secondaryParamValue: 2.2,
        ),
      ],
    );
  }
}
