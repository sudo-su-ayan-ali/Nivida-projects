// ============================================================
// ShikshaHub — Mock Data Layer (Dart)
// Multi-tenant educational platform sample data
// ============================================================

import 'package:flutter/material.dart';

enum CourseType { animation, standard, live }
enum CourseLevel { beginner, intermediate, advanced }
enum TenantStatus { pending, approved, rejected }
enum RoleKey { student, coordinator, admin, masterAdmin, superAdmin }

extension CourseTypeX on CourseType {
  String get label {
    switch (this) {
      case CourseType.animation:
        return 'Animation-Based';
      case CourseType.standard:
        return 'Standard Batch';
      case CourseType.live:
        return 'Live Workshop';
    }
  }

  String get emoji {
    switch (this) {
      case CourseType.animation:
        return '✨';
      case CourseType.standard:
        return '📚';
      case CourseType.live:
        return '🔴';
    }
  }
}

extension TenantStatusX on TenantStatus {
  String get label {
    switch (this) {
      case TenantStatus.pending:
        return 'Pending Review';
      case TenantStatus.approved:
        return 'Approved';
      case TenantStatus.rejected:
        return 'Rejected';
    }
  }
}

extension CourseLevelX on CourseLevel {
  String get label {
    switch (this) {
      case CourseLevel.beginner:
        return 'Beginner';
      case CourseLevel.intermediate:
        return 'Intermediate';
      case CourseLevel.advanced:
        return 'Advanced';
    }
  }
}

class Course {
  final String id;
  final String title;
  final String subtitle;
  final CourseType type;
  final CourseLevel level;
  final String category;
  final String org;
  final String instructor;
  final double rating;
  final int students;
  final String duration;
  final int lessons;
  final int price;
  final int? originalPrice;
  final List<String> tags;
  final List<int> gradient;
  final String emoji;
  final List<SyllabusModule> syllabus;
  final bool isPaused;

  const Course({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.level,
    required this.category,
    required this.org,
    required this.instructor,
    required this.rating,
    required this.students,
    required this.duration,
    required this.lessons,
    required this.price,
    this.originalPrice,
    required this.tags,
    required this.gradient,
    required this.emoji,
    required this.syllabus,
    this.isPaused = false,
  });

  Course copyWith({
    String? title,
    String? subtitle,
    CourseType? type,
    CourseLevel? level,
    String? category,
    String? org,
    String? instructor,
    String? duration,
    int? lessons,
    int? price,
    bool? isPaused,
  }) {
    return Course(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      type: type ?? this.type,
      level: level ?? this.level,
      category: category ?? this.category,
      org: org ?? this.org,
      instructor: instructor ?? this.instructor,
      rating: rating,
      students: students,
      duration: duration ?? this.duration,
      lessons: lessons ?? this.lessons,
      price: price ?? this.price,
      originalPrice: originalPrice,
      tags: tags,
      gradient: gradient,
      emoji: emoji,
      syllabus: syllabus,
      isPaused: isPaused ?? this.isPaused,
    );
  }
}

class SyllabusModule {
  final String title;
  final int lessons;
  final bool preview;
  const SyllabusModule({required this.title, required this.lessons, this.preview = false});
}

class Tenant {
  final String id;
  final String orgName;
  final String contactPerson;
  final String email;
  final String phone;
  final String city;
  final String plan;
  final int seats;
  final TenantStatus status;
  final String submittedOn;
  final List<TenantDoc> docs;
  final int revenue;
  final int studentsCount;

  const Tenant({
    required this.id,
    required this.orgName,
    required this.contactPerson,
    required this.email,
    required this.phone,
    required this.city,
    required this.plan,
    required this.seats,
    required this.status,
    required this.submittedOn,
    required this.docs,
    this.revenue = 0,
    this.studentsCount = 0,
  });
}

class TenantDoc {
  final String name;
  final String type;
  final String size;
  final bool verified;
  const TenantDoc({required this.name, required this.type, required this.size, this.verified = false});
}

class BatchStudent {
  final String id;
  final String name;
  final String avatar;
  final String email;
  final int progress;
  final String lastActive;
  final int testsCompleted;
  final int avgScore;
  const BatchStudent({
    required this.id,
    required this.name,
    required this.avatar,
    required this.email,
    required this.progress,
    required this.lastActive,
    required this.testsCompleted,
    required this.avgScore,
  });
}

class TestSeries {
  final String id;
  final String title;
  final String subject;
  final int questions;
  final String duration;
  final String scheduledOn;
  final int attempts;
  final String status;
  const TestSeries({
    required this.id,
    required this.title,
    required this.subject,
    required this.questions,
    required this.duration,
    required this.scheduledOn,
    required this.attempts,
    required this.status,
  });
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String time;
  final String type;
  final bool read;
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.type,
    required this.read,
  });
}

class Resource {
  final String id;
  final String title;
  final String type;
  final String size;
  final String uploadedOn;
  final String module;
  final String? externalUrl;
  final String? storagePath;
  final String? courseCode;
  const Resource({
    required this.id,
    required this.title,
    required this.type,
    required this.size,
    required this.uploadedOn,
    required this.module,
    this.externalUrl,
    this.storagePath,
    this.courseCode,
  });
}

class LessonNote {
  final String id;
  final String title;
  final String content;
  final List<String> keyPoints;
  const LessonNote({required this.id, required this.title, required this.content, required this.keyPoints});
}

// ============================================================
// Courses
// ============================================================

final List<Course> courses = [
  Course(
    id: 'c1',
    title: 'Newtonian Mechanics in Motion',
    subtitle: 'Visual physics through animated simulations',
    type: CourseType.animation,
    level: CourseLevel.intermediate,
    category: 'Physics',
    org: 'Vidya Mandir Trust',
    instructor: 'Dr. Ananya Rao',
    rating: 4.9,
    students: 3420,
    duration: '18h 30m',
    lessons: 42,
    price: 1499,
    originalPrice: 2999,
    tags: ['Animation-Based', 'Interactive', 'JEE'],
    gradient: [0xFFFB923C, 0xFFF43F5E],
    emoji: '🍎',
    syllabus: [
      SyllabusModule(title: 'Laws of Motion', lessons: 8, preview: true),
      SyllabusModule(title: 'Gravitation & Orbits', lessons: 6),
      SyllabusModule(title: 'Work, Energy & Power', lessons: 7),
      SyllabusModule(title: 'Rotational Dynamics', lessons: 9),
      SyllabusModule(title: 'Oscillations & Waves', lessons: 12),
    ],
  ),
  Course(
    id: 'c2',
    title: 'Organic Chemistry Reactions Visualized',
    subtitle: 'Mechanism animations for every reaction type',
    type: CourseType.animation,
    level: CourseLevel.advanced,
    category: 'Chemistry',
    org: 'BrightMind Academy',
    instructor: 'Prof. Karthik Iyer',
    rating: 4.8,
    students: 2180,
    duration: '22h 15m',
    lessons: 56,
    price: 1799,
    originalPrice: 3499,
    tags: ['Animation-Based', 'NEET', 'JEE'],
    gradient: [0xFF34D399, 0xFF0D9488],
    emoji: '🧪',
    syllabus: [
      SyllabusModule(title: 'Hydrocarbons', lessons: 10, preview: true),
      SyllabusModule(title: 'Alcohols & Phenols', lessons: 12),
      SyllabusModule(title: 'Aldehydes & Ketones', lessons: 14),
      SyllabusModule(title: 'Amines', lessons: 8),
      SyllabusModule(title: 'Biomolecules', lessons: 12),
    ],
  ),
  Course(
    id: 'c3',
    title: 'Cell Biology — Live Workshop Series',
    subtitle: 'Real-time microscopy sessions with Q&A',
    type: CourseType.live,
    level: CourseLevel.beginner,
    category: 'Biology',
    org: 'GreenField Institute',
    instructor: 'Dr. Meera Nair',
    rating: 4.7,
    students: 1540,
    duration: '12h',
    lessons: 16,
    price: 999,
    originalPrice: 1999,
    tags: ['Live Workshop', 'NEET', 'Interactive'],
    gradient: [0xFFA3E635, 0xFF16A34A],
    emoji: '🧬',
    syllabus: [
      SyllabusModule(title: 'Cell Structure', lessons: 3, preview: true),
      SyllabusModule(title: 'Cell Cycle', lessons: 4),
      SyllabusModule(title: 'Cellular Respiration', lessons: 5),
      SyllabusModule(title: 'Photosynthesis', lessons: 4),
    ],
  ),
  Course(
    id: 'c4',
    title: 'Algebra Masterclass — Standard Batch',
    subtitle: 'Foundation to advanced problem solving',
    type: CourseType.standard,
    level: CourseLevel.intermediate,
    category: 'Mathematics',
    org: 'Vidya Mandir Trust',
    instructor: 'Sri. Ramesh Joshi',
    rating: 4.6,
    students: 4100,
    duration: '28h',
    lessons: 64,
    price: 1299,
    originalPrice: 2499,
    tags: ['Standard Batch', 'JEE', 'Foundation'],
    gradient: [0xFFFCD34D, 0xFFEA580C],
    emoji: '📐',
    syllabus: [
      SyllabusModule(title: 'Quadratic Equations', lessons: 12, preview: true),
      SyllabusModule(title: 'Sequences & Series', lessons: 14),
      SyllabusModule(title: 'Permutations & Combinations', lessons: 16),
      SyllabusModule(title: 'Binomial Theorem', lessons: 10),
      SyllabusModule(title: 'Matrices & Determinants', lessons: 12),
    ],
  ),
  Course(
    id: 'c5',
    title: 'Indian History Through Animated Maps',
    subtitle: 'Visual storytelling of empires and freedom struggle',
    type: CourseType.animation,
    level: CourseLevel.beginner,
    category: 'Social Science',
    org: 'Heritage Learning Hub',
    instructor: 'Dr. Sushmita Ghosh',
    rating: 4.9,
    students: 2870,
    duration: '15h',
    lessons: 38,
    price: 899,
    originalPrice: 1799,
    tags: ['Animation-Based', 'UPSC', 'Storytelling'],
    gradient: [0xFFFB7185, 0xFFDB2777],
    emoji: '🏛️',
    syllabus: [
      SyllabusModule(title: 'Ancient India', lessons: 10, preview: true),
      SyllabusModule(title: 'Medieval India', lessons: 12),
      SyllabusModule(title: 'Mughal Era', lessons: 8),
      SyllabusModule(title: 'Freedom Struggle', lessons: 8),
    ],
  ),
  Course(
    id: 'c6',
    title: 'Python Programming — Live Cohort',
    subtitle: 'Build real projects with mentor support',
    type: CourseType.live,
    level: CourseLevel.beginner,
    category: 'Computer Science',
    org: 'CodeCraft Academy',
    instructor: 'Mr. Arjun Kapoor',
    rating: 4.8,
    students: 5230,
    duration: '30h',
    lessons: 48,
    price: 1999,
    originalPrice: 3999,
    tags: ['Live Workshop', 'Coding', 'Projects'],
    gradient: [0xFF22D3EE, 0xFF3B82F6],
    emoji: '🐍',
    syllabus: [
      SyllabusModule(title: 'Python Basics', lessons: 10, preview: true),
      SyllabusModule(title: 'Data Structures', lessons: 12),
      SyllabusModule(title: 'OOP Concepts', lessons: 10),
      SyllabusModule(title: 'Web Scraping', lessons: 8),
      SyllabusModule(title: 'Final Project', lessons: 8),
    ],
  ),
  Course(
    id: 'c7',
    title: 'Trigonometry Animated',
    subtitle: 'See angles, waves, and identities come alive',
    type: CourseType.animation,
    level: CourseLevel.intermediate,
    category: 'Mathematics',
    org: 'BrightMind Academy',
    instructor: 'Ms. Priya Menon',
    rating: 4.7,
    students: 1980,
    duration: '10h 45m',
    lessons: 28,
    price: 799,
    originalPrice: 1499,
    tags: ['Animation-Based', 'JEE', 'Visual'],
    gradient: [0xFFA78BFA, 0xFF7C3AED],
    emoji: '📐',
    syllabus: [
      SyllabusModule(title: 'Trigonometric Ratios', lessons: 6, preview: true),
      SyllabusModule(title: 'Identities', lessons: 8),
      SyllabusModule(title: 'Inverse Functions', lessons: 7),
      SyllabusModule(title: 'Heights & Distances', lessons: 7),
    ],
  ),
  Course(
    id: 'c8',
    title: 'Economics Through Interactive Charts',
    subtitle: 'GDP, inflation, and markets animated',
    type: CourseType.animation,
    level: CourseLevel.advanced,
    category: 'Economics',
    org: 'Heritage Learning Hub',
    instructor: 'Dr. Vivek Sharma',
    rating: 4.6,
    students: 1340,
    duration: '14h',
    lessons: 32,
    price: 1199,
    originalPrice: 2299,
    tags: ['Animation-Based', 'UPSC', 'Data Viz'],
    gradient: [0xFFFDE047, 0xFFD97706],
    emoji: '📊',
    syllabus: [
      SyllabusModule(title: 'Microeconomics', lessons: 10, preview: true),
      SyllabusModule(title: 'Macroeconomics', lessons: 12),
      SyllabusModule(title: 'Indian Economy', lessons: 10),
    ],
  ),
];

// ============================================================
// Tenants
// ============================================================

final List<Tenant> tenants = [
  Tenant(
    id: 't1',
    orgName: 'Vidya Mandir Trust',
    contactPerson: 'Dr. Ananya Rao',
    email: 'admin@vidyamandir.edu',
    phone: '+91 98765 43210',
    city: 'Bengaluru, KA',
    plan: 'Enterprise',
    seats: 500,
    status: TenantStatus.pending,
    submittedOn: '2026-09-04',
    docs: [
      TenantDoc(name: 'GST_Certificate.pdf', type: 'PDF', size: '2.4 MB', verified: true),
      TenantDoc(name: 'Trust_Registration.pdf', type: 'PDF', size: '1.8 MB', verified: true),
      TenantDoc(name: 'PAN_Card.jpg', type: 'Image', size: '640 KB'),
      TenantDoc(name: 'Address_Proof.pdf', type: 'PDF', size: '1.1 MB'),
    ],
  ),
  Tenant(
    id: 't2',
    orgName: 'BrightMind Academy',
    contactPerson: 'Prof. Karthik Iyer',
    email: 'info@brightmind.in',
    phone: '+91 98220 11223',
    city: 'Pune, MH',
    plan: 'Growth',
    seats: 200,
    status: TenantStatus.pending,
    submittedOn: '2026-09-05',
    docs: [
      TenantDoc(name: 'Company_Incorporation.pdf', type: 'PDF', size: '3.1 MB', verified: true),
      TenantDoc(name: 'GST_Certificate.pdf', type: 'PDF', size: '2.0 MB', verified: true),
      TenantDoc(name: 'Director_PAN.pdf', type: 'PDF', size: '890 KB'),
    ],
  ),
  Tenant(
    id: 't3',
    orgName: 'GreenField Institute',
    contactPerson: 'Dr. Meera Nair',
    email: 'principal@greenfield.edu',
    phone: '+91 91100 44556',
    city: 'Kochi, KL',
    plan: 'Enterprise',
    seats: 800,
    status: TenantStatus.approved,
    submittedOn: '2026-08-20',
    docs: [
      TenantDoc(name: 'Society_Registration.pdf', type: 'PDF', size: '2.6 MB', verified: true),
      TenantDoc(name: '12A_Exemption.pdf', type: 'PDF', size: '1.4 MB', verified: true),
      TenantDoc(name: '80G_Certificate.pdf', type: 'PDF', size: '1.2 MB', verified: true),
    ],
    revenue: 482000,
    studentsCount: 612,
  ),
  Tenant(
    id: 't4',
    orgName: 'CodeCraft Academy',
    contactPerson: 'Mr. Arjun Kapoor',
    email: 'hello@codecraft.tech',
    phone: '+91 90090 88776',
    city: 'Hyderabad, TS',
    plan: 'Growth',
    seats: 250,
    status: TenantStatus.approved,
    submittedOn: '2026-08-15',
    docs: [
      TenantDoc(name: 'Pvt_Ltd_Certificate.pdf', type: 'PDF', size: '2.2 MB', verified: true),
      TenantDoc(name: 'GST_Registration.pdf', type: 'PDF', size: '1.9 MB', verified: true),
    ],
    revenue: 318500,
    studentsCount: 423,
  ),
  Tenant(
    id: 't5',
    orgName: 'Heritage Learning Hub',
    contactPerson: 'Dr. Sushmita Ghosh',
    email: 'contact@heritagehub.in',
    phone: '+91 98300 22110',
    city: 'Kolkata, WB',
    plan: 'Starter',
    seats: 50,
    status: TenantStatus.rejected,
    submittedOn: '2026-08-28',
    docs: [
      TenantDoc(name: 'Proprietorship_Proof.pdf', type: 'PDF', size: '1.5 MB', verified: false),
      TenantDoc(name: 'Aadhaar_Card.pdf', type: 'PDF', size: '780 KB', verified: false),
    ],
  ),
  Tenant(
    id: 't6',
    orgName: 'Sunrise Tutorials',
    contactPerson: 'Sri. Ramesh Joshi',
    email: 'sunrise.tutorials@gmail.com',
    phone: '+91 94488 33221',
    city: 'Mysuru, KA',
    plan: 'Starter',
    seats: 75,
    status: TenantStatus.pending,
    submittedOn: '2026-09-06',
    docs: [
      TenantDoc(name: 'Shop_Act_License.pdf', type: 'PDF', size: '1.7 MB', verified: true),
      TenantDoc(name: 'PAN_Card.pdf', type: 'PDF', size: '650 KB'),
    ],
  ),
];

// ============================================================
// Batch Students
// ============================================================

final List<BatchStudent> batchStudents = [
  BatchStudent(id: 's1', name: 'Aarav Patel', avatar: 'AP', email: 'aarav.p@student.in', progress: 78, lastActive: '2h ago', testsCompleted: 12, avgScore: 86),
  BatchStudent(id: 's2', name: 'Diya Sharma', avatar: 'DS', email: 'diya.s@student.in', progress: 92, lastActive: '30m ago', testsCompleted: 14, avgScore: 94),
  BatchStudent(id: 's3', name: 'Vihaan Reddy', avatar: 'VR', email: 'vihaan.r@student.in', progress: 65, lastActive: '1d ago', testsCompleted: 10, avgScore: 72),
  BatchStudent(id: 's4', name: 'Anaya Singh', avatar: 'AS', email: 'anaya.s@student.in', progress: 88, lastActive: '4h ago', testsCompleted: 13, avgScore: 89),
  BatchStudent(id: 's5', name: 'Arjun Nair', avatar: 'AN', email: 'arjun.n@student.in', progress: 45, lastActive: '3d ago', testsCompleted: 7, avgScore: 64),
  BatchStudent(id: 's6', name: 'Saanvi Iyer', avatar: 'SI', email: 'saanvi.i@student.in', progress: 95, lastActive: '1h ago', testsCompleted: 14, avgScore: 97),
  BatchStudent(id: 's7', name: 'Reyansh Gupta', avatar: 'RG', email: 'reyansh.g@student.in', progress: 72, lastActive: '5h ago', testsCompleted: 11, avgScore: 81),
  BatchStudent(id: 's8', name: 'Ishita Verma', avatar: 'IV', email: 'ishita.v@student.in', progress: 58, lastActive: '2d ago', testsCompleted: 9, avgScore: 75),
  BatchStudent(id: 's9', name: 'Kabir Malhotra', avatar: 'KM', email: 'kabir.m@student.in', progress: 81, lastActive: '6h ago', testsCompleted: 12, avgScore: 83),
  BatchStudent(id: 's10', name: 'Myra Krishnan', avatar: 'MK', email: 'myra.k@student.in', progress: 67, lastActive: '1d ago', testsCompleted: 10, avgScore: 78),
];

// ============================================================
// Test Series
// ============================================================

final List<TestSeries> testSeries = [
  TestSeries(id: 'ts1', title: 'Mechanics Mock Test — Full Syllabus', subject: 'Physics', questions: 60, duration: '180 min', scheduledOn: 'Sep 10, 10:00 AM', attempts: 0, status: 'scheduled'),
  TestSeries(id: 'ts2', title: 'Organic Chemistry Rapid Fire', subject: 'Chemistry', questions: 40, duration: '90 min', scheduledOn: 'Sep 08, 4:00 PM', attempts: 0, status: 'live'),
  TestSeries(id: 'ts3', title: 'Algebra Problem Set 4', subject: 'Mathematics', questions: 30, duration: '75 min', scheduledOn: 'Sep 12, 11:00 AM', attempts: 0, status: 'scheduled'),
  TestSeries(id: 'ts4', title: 'Cell Biology Quiz', subject: 'Biology', questions: 25, duration: '45 min', scheduledOn: 'Sep 02, 2:00 PM', attempts: 348, status: 'completed'),
  TestSeries(id: 'ts5', title: 'History Map Identification', subject: 'Social Science', questions: 20, duration: '40 min', scheduledOn: 'Sep 15, 3:00 PM', attempts: 0, status: 'draft'),
];

// ============================================================
// Notifications
// ============================================================

final List<AppNotification> notifications = [
  AppNotification(id: 'n1', title: 'New test scheduled', body: 'Mechanics Mock Test on Sep 10, 10:00 AM. 60 questions, 180 minutes.', time: '5 min ago', type: 'course', read: false),
  AppNotification(id: 'n2', title: 'Live workshop starting soon', body: 'Cell Biology live session with Dr. Meera Nair starts in 30 minutes.', time: '28 min ago', type: 'warning', read: false),
  AppNotification(id: 'n3', title: 'Assignment graded', body: 'Your Algebra Problem Set 3 has been graded. Score: 87/100.', time: '2h ago', type: 'success', read: false),
  AppNotification(id: 'n4', title: 'New resource added', body: 'PDF notes for "Gravitation & Orbits" uploaded by instructor.', time: '5h ago', type: 'info', read: true),
  AppNotification(id: 'n5', title: 'Course progress milestone', body: 'Congratulations! You\'ve completed 75% of Newtonian Mechanics.', time: '1d ago', type: 'success', read: true),
];

// ============================================================
// Resources
// ============================================================

final List<Resource> resources = [
  Resource(id: 'r1', title: 'Laws of Motion — Complete Notes', type: 'pdf', size: '4.2 MB', uploadedOn: '2026-09-01', module: 'Mechanics'),
  Resource(id: 'r2', title: 'Gravitation Lecture Recording', type: 'recording', size: '285 MB', uploadedOn: '2026-09-03', module: 'Mechanics'),
  Resource(id: 'r3', title: 'Work-Energy Problem Set', type: 'assignment', size: '1.1 MB', uploadedOn: '2026-08-29', module: 'Mechanics'),
  Resource(id: 'r4', title: 'Rotational Dynamics — Quick Revision', type: 'notes', size: '890 KB', uploadedOn: '2026-08-25', module: 'Mechanics'),
  Resource(id: 'r5', title: 'Oscillations — Animated Concepts', type: 'pdf', size: '3.5 MB', uploadedOn: '2026-08-20', module: 'Mechanics'),
  Resource(id: 'r6', title: 'Live Session — Q&A Recording', type: 'recording', size: '412 MB', uploadedOn: '2026-09-05', module: 'Mechanics'),
];

// ============================================================
// Chart Data
// ============================================================

class MonthlyData {
  final String month;
  final int revenue;
  final int students;
  const MonthlyData({required this.month, required this.revenue, required this.students});
}

final List<MonthlyData> orgRevenueData = [
  MonthlyData(month: 'Apr', revenue: 285000, students: 1240),
  MonthlyData(month: 'May', revenue: 312000, students: 1380),
  MonthlyData(month: 'Jun', revenue: 348000, students: 1520),
  MonthlyData(month: 'Jul', revenue: 395000, students: 1685),
  MonthlyData(month: 'Aug', revenue: 442000, students: 1840),
  MonthlyData(month: 'Sep', revenue: 482000, students: 2010),
];

class PlatformMetrics {
  final int totalOrgs;
  final int activeOrgs;
  final int pendingApprovals;
  final int totalStudents;
  final int totalCourses;
  final int totalRevenue;
  final double monthlyGrowth;
  final int activeBatches;
  final int liveWorkshops;
  const PlatformMetrics({
    this.totalOrgs = 6,
    this.activeOrgs = 2,
    this.pendingApprovals = 3,
    this.totalStudents = 2010,
    this.totalCourses = 48,
    this.totalRevenue = 482000,
    this.monthlyGrowth = 12.4,
    this.activeBatches = 18,
    this.liveWorkshops = 4,
  });
}

const PlatformMetrics platformMetrics = PlatformMetrics();

class BatchPerformance {
  final String batch;
  final int students;
  final int avgScore;
  final int completion;
  const BatchPerformance({required this.batch, required this.students, required this.avgScore, required this.completion});
}

final List<BatchPerformance> batchPerformance = [
  BatchPerformance(batch: 'JEE-2026-A', students: 32, avgScore: 84, completion: 78),
  BatchPerformance(batch: 'JEE-2026-B', students: 28, avgScore: 79, completion: 72),
  BatchPerformance(batch: 'NEET-2026-A', students: 35, avgScore: 88, completion: 85),
  BatchPerformance(batch: 'NEET-2026-B', students: 30, avgScore: 81, completion: 76),
  BatchPerformance(batch: 'Found-10-A', students: 40, avgScore: 76, completion: 68),
];

// ============================================================
// Bhashini Languages
// ============================================================

class BhashiniLang {
  final String code;
  final String label;
  final String native;
  const BhashiniLang({required this.code, required this.label, required this.native});
}

final List<BhashiniLang> bhashiniLanguages = [
  BhashiniLang(code: 'en', label: 'English', native: 'English'),
  BhashiniLang(code: 'hi', label: 'Hindi', native: 'हिन्दी'),
  BhashiniLang(code: 'bn', label: 'Bengali', native: 'বাংলা'),
  BhashiniLang(code: 'ta', label: 'Tamil', native: 'தமிழ்'),
  BhashiniLang(code: 'te', label: 'Telugu', native: 'తెలుగు'),
  BhashiniLang(code: 'mr', label: 'Marathi', native: 'मराठी'),
  BhashiniLang(code: 'kn', label: 'Kannada', native: 'ಕನ್ನಡ'),
  BhashiniLang(code: 'ml', label: 'Malayalam', native: 'മലയാളം'),
  BhashiniLang(code: 'gu', label: 'Gujarati', native: 'ગુજરાતી'),
  BhashiniLang(code: 'pa', label: 'Punjabi', native: 'ਪੰਜਾਬੀ'),
];

// ============================================================
// Lesson Notes
// ============================================================

final List<LessonNote> lessonNotes = [
  LessonNote(
    id: 'ln1',
    title: "Newton's First Law",
    content: "An object at rest stays at rest, and an object in motion stays in motion with the same speed and in the same direction unless acted upon by an unbalanced external force. This is also known as the Law of Inertia. The animation on the left demonstrates a block on a frictionless surface — observe how it continues moving until an external force (the red arrow) is applied.",
    keyPoints: [
      'Inertia is the resistance of an object to changes in its state of motion',
      'Mass is a quantitative measure of inertia',
      'No external force means no acceleration',
    ],
  ),
  LessonNote(
    id: 'ln2',
    title: "Newton's Second Law",
    content: "The acceleration of an object is directly proportional to the net force acting on it and inversely proportional to its mass. Mathematically: F = m × a. In the animation, try adjusting the mass slider and observe how the same force produces different accelerations.",
    keyPoints: [
      'F = ma is the foundation of classical mechanics',
      'Force and acceleration are vectors — direction matters',
      '1 Newton = 1 kg·m/s²',
    ],
  ),
  LessonNote(
    id: 'ln3',
    title: "Newton's Third Law",
    content: "For every action, there is an equal and opposite reaction. When object A exerts a force on object B, object B simultaneously exerts a force of equal magnitude and opposite direction on object A. Watch the two-body animation — both objects move apart with equal momentum.",
    keyPoints: [
      'Forces always occur in pairs',
      'Action and reaction act on different bodies',
      'Momentum is conserved in isolated systems',
    ],
  ),
];

List<LessonNote> lessonNotesForCourse(Course course) {
  switch (course.id) {
    case 'c1':
      return lessonNotes;
    case 'c2':
      return const [
        LessonNote(
          id: 'c2_1',
          title: 'Hydrocarbons & Bonding',
          content:
              'Hydrocarbons form the backbone of organic chemistry, classified into alkanes, alkenes, alkynes, and aromatic compounds based on carbon-carbon hybridization and bond order.',
          keyPoints: [
            'sp³ carbons form tetrahedral single bonds (109.5°)',
            'sp² carbons form planar double bonds (120°)',
            'Pi bonds drive electrophilic addition reactions',
          ],
        ),
        LessonNote(
          id: 'c2_2',
          title: 'Alcohols & Phenols',
          content:
              'Hydroxyl (-OH) groups determine hydrogen bonding, boiling points, and acidity. Phenols are more acidic than aliphatic alcohols due to resonance stabilization of the phenoxide ion.',
          keyPoints: [
            'Intermolecular H-bonding raises boiling points',
            'Phenoxide ion stability increases acidity',
            'Primary alcohols oxidize to aldehydes and acids',
          ],
        ),
        LessonNote(
          id: 'c2_3',
          title: 'Aldehydes & Ketones',
          content:
              'The carbonyl group (C=O) undergoes nucleophilic addition because the carbonyl carbon is electrophilic.',
          keyPoints: [
            'Aldehydes are generally more reactive than ketones',
            'Tollens reagent distinguishes aldehydes from ketones',
            'Aldol condensation forms beta-hydroxy carbonyls',
          ],
        ),
      ];
    case 'c3':
      return const [
        LessonNote(
          id: 'c3_1',
          title: 'Cell Structure & Organelles',
          content:
              'Eukaryotic cells compartmentalize biochemical reactions inside membrane-bound organelles such as the nucleus, mitochondria, endoplasmic reticulum, and Golgi apparatus.',
          keyPoints: [
            'Plasma membrane follows the fluid mosaic model',
            'Mitochondria generate ATP via oxidative phosphorylation',
            'Ribosomes synthesize proteins on rough ER or cytosol',
          ],
        ),
        LessonNote(
          id: 'c3_2',
          title: 'Cell Cycle & Mitosis',
          content:
              'Cells grow during interphase (G1, S, G2) and divide during M phase to produce two genetically identical daughter cells.',
          keyPoints: [
            'DNA replication occurs during S phase',
            'Checkpoints prevent damaged DNA from dividing',
            'Spindle fibers separate sister chromatids in anaphase',
          ],
        ),
        LessonNote(
          id: 'c3_3',
          title: 'Cellular Respiration',
          content:
              'Glycolysis, the Krebs cycle, and the electron transport chain convert glucose into usable cellular energy (ATP).',
          keyPoints: [
            'Glycolysis occurs in the cytoplasm yielding 2 net ATP',
            'Krebs cycle takes place in the mitochondrial matrix',
            'Oxygen acts as the final electron acceptor',
          ],
        ),
      ];
    case 'c4':
      return const [
        LessonNote(
          id: 'c4_1',
          title: 'Quadratic Equations',
          content:
              'A quadratic equation has the standard form ax² + bx + c = 0 (a ≠ 0). Its roots depend on the discriminant Δ = b² - 4ac, which determines whether roots are real, equal, or complex.',
          keyPoints: [
            'Quadratic formula: x = (-b ± √(b² - 4ac)) / 2a',
            'Sum of roots α + β = -b/a and product αβ = c/a',
            'Δ > 0 gives two distinct real roots; Δ = 0 gives equal roots',
          ],
        ),
        LessonNote(
          id: 'c4_2',
          title: 'Sequences & Series',
          content:
              'Arithmetic progressions (AP) grow by a constant difference d, while geometric progressions (GP) scale by a constant ratio r.',
          keyPoints: [
            'AP nth term: aₙ = a + (n - 1)d',
            'GP nth term: aₙ = a · r^(n - 1)',
            'Infinite GP sum S∞ = a / (1 - r) when |r| < 1',
          ],
        ),
        LessonNote(
          id: 'c4_3',
          title: 'Permutations & Combinations',
          content:
              'Permutations count ordered arrangements (ⁿPᵣ), whereas combinations count unordered selections (ⁿCᵣ).',
          keyPoints: [
            'ⁿPᵣ = n! / (n - r)! when order matters',
            'ⁿCᵣ = n! / (r!(n - r)!) when order does not matter',
            'Pascal identity: ⁿCᵣ + ⁿCᵣ₋₁ = ⁿ⁺¹Cᵣ',
          ],
        ),
        LessonNote(
          id: 'c4_4',
          title: 'Matrices & Determinants',
          content:
              'Matrices represent linear transformations and systems of linear equations; determinants indicate invertibility.',
          keyPoints: [
            'Matrix multiplication is associative, not commutative',
            'A square matrix is invertible iff det(A) ≠ 0',
            'Cramer rule solves linear systems using determinants',
          ],
        ),
      ];
    default:
      return course.syllabus
          .asMap()
          .entries
          .map(
            (e) => LessonNote(
              id: '${course.id}_${e.key + 1}',
              title: e.value.title,
              content:
                  'Interactive module "${e.value.title}" in ${course.title} (${course.category}). Explore key concepts, adjust simulation parameters, and complete the checkpoint quiz to track mastery.',
              keyPoints: [
                'Core principles of ${e.value.title}',
                '${e.value.lessons} structured lessons with practice',
                'Complete checkpoint quiz before advancing',
              ],
            ),
          )
          .toList();
  }
}

// ============================================================
// Helpers
// ============================================================

Course? findCourse(String id) {
  try {
    return courses.firstWhere((c) => c.id == id);
  } catch (_) {
    return null;
  }
}

String formatINR(int amount) {
  return '₹${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+\d$)'), (m) => '${m[1]},')}';
}

String formatCompact(int n) {
  if (n >= 100000) return '${(n / 100000).toStringAsFixed(1)}L+';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k+';
  return n.toString();
}

// ============================================================
// Super Admin — Master Admin Organizations
// ============================================================

class MasterAdminOrg {
  final String id;
  final String orgName;
  final String ownerName;
  final String email;
  final String phone;
  final int tenantsCount;
  final int learnersCount;
  final int revenue;
  final String status; // Active | Suspended | Pending
  final String plan;
  final String joinedOn;
  const MasterAdminOrg({
    required this.id,
    required this.orgName,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.tenantsCount,
    required this.learnersCount,
    required this.revenue,
    required this.status,
    required this.plan,
    required this.joinedOn,
  });
}

final List<MasterAdminOrg> masterAdminOrgs = [
  MasterAdminOrg(
    id: 'mo1',
    orgName: 'Vidya Mandir Trust',
    ownerName: 'Dr. Ananya Rao',
    email: 'admin@vidyamandir.edu',
    phone: '+91 98765 43210',
    tenantsCount: 12,
    learnersCount: 842,
    revenue: 482000,
    status: 'Active',
    plan: 'Enterprise',
    joinedOn: '2026-01-15',
  ),
  MasterAdminOrg(
    id: 'mo2',
    orgName: 'BrightMind Academy',
    ownerName: 'Prof. Karthik Iyer',
    email: 'info@brightmind.in',
    phone: '+91 98220 11223',
    tenantsCount: 8,
    learnersCount: 534,
    revenue: 318500,
    status: 'Active',
    plan: 'Growth',
    joinedOn: '2026-02-20',
  ),
  MasterAdminOrg(
    id: 'mo3',
    orgName: 'GreenField Institute',
    ownerName: 'Dr. Meera Nair',
    email: 'principal@greenfield.edu',
    phone: '+91 91100 44556',
    tenantsCount: 15,
    learnersCount: 1023,
    revenue: 612000,
    status: 'Active',
    plan: 'Enterprise',
    joinedOn: '2026-01-08',
  ),
  MasterAdminOrg(
    id: 'mo4',
    orgName: 'CodeCraft Academy',
    ownerName: 'Mr. Arjun Kapoor',
    email: 'hello@codecraft.tech',
    phone: '+91 90090 88776',
    tenantsCount: 6,
    learnersCount: 423,
    revenue: 224000,
    status: 'Active',
    plan: 'Growth',
    joinedOn: '2026-03-12',
  ),
  MasterAdminOrg(
    id: 'mo5',
    orgName: 'Heritage Learning Hub',
    ownerName: 'Dr. Sushmita Ghosh',
    email: 'contact@heritagehub.in',
    phone: '+91 98300 22110',
    tenantsCount: 3,
    learnersCount: 156,
    revenue: 78000,
    status: 'Pending',
    plan: 'Starter',
    joinedOn: '2026-08-28',
  ),
  MasterAdminOrg(
    id: 'mo6',
    orgName: 'Sunrise Tutorials',
    ownerName: 'Sri. Ramesh Joshi',
    email: 'sunrise.tutorials@gmail.com',
    phone: '+91 94488 33221',
    tenantsCount: 2,
    learnersCount: 89,
    revenue: 42000,
    status: 'Suspended',
    plan: 'Starter',
    joinedOn: '2026-04-05',
  ),
];

// ============================================================
// Yearly Revenue Data (12 months) for platform revenue graph
// ============================================================

class MonthlyRevenue {
  final String month;
  final int revenue;
  final int tenants;
  const MonthlyRevenue({required this.month, required this.revenue, required this.tenants});
}

final List<MonthlyRevenue> yearlyRevenue = [
  MonthlyRevenue(month: 'Jan', revenue: 285000, tenants: 8),
  MonthlyRevenue(month: 'Feb', revenue: 312000, tenants: 10),
  MonthlyRevenue(month: 'Mar', revenue: 348000, tenants: 12),
  MonthlyRevenue(month: 'Apr', revenue: 395000, tenants: 14),
  MonthlyRevenue(month: 'May', revenue: 442000, tenants: 15),
  MonthlyRevenue(month: 'Jun', revenue: 482000, tenants: 16),
  MonthlyRevenue(month: 'Jul', revenue: 524000, tenants: 18),
  MonthlyRevenue(month: 'Aug', revenue: 568000, tenants: 20),
  MonthlyRevenue(month: 'Sep', revenue: 612000, tenants: 22),
  MonthlyRevenue(month: 'Oct', revenue: 658000, tenants: 24),
  MonthlyRevenue(month: 'Nov', revenue: 702000, tenants: 25),
  MonthlyRevenue(month: 'Dec', revenue: 748000, tenants: 27),
];

// ============================================================
// Analytics — Revenue breakdown by source
// ============================================================

class RevenueSource {
  final String label;
  final int amount;
  final double percentage;
  final Color color;
  const RevenueSource({required this.label, required this.amount, required this.percentage, required this.color});
}

// Import color at top would cause circular dep, so use plain ints here
final List<RevenueSource> revenueSources = [
  RevenueSource(label: 'Course Enrollment', amount: 2840000, percentage: 48.5, color: const Color(0xFF818CF8)),
  RevenueSource(label: 'Live Workshops', amount: 1260000, percentage: 21.5, color: const Color(0xFF10B981)),
  RevenueSource(label: 'Test Series', amount: 890000, percentage: 15.2, color: const Color(0xFFF59E0B)),
  RevenueSource(label: 'Subscriptions', amount: 580000, percentage: 9.9, color: const Color(0xFFEC4899)),
  RevenueSource(label: 'Certifications', amount: 310000, percentage: 4.9, color: const Color(0xFF0EA5E9)),
];

// ============================================================
// Detailed Approvals Data
// ============================================================

class ApprovalRequest {
  final String id;
  final String orgName;
  final String requesterName;
  final String email;
  final String phone;
  final String requestType; // New Tenant | Plan Upgrade | Document Update | Feature Access
  final String plan;
  final int seats;
  final String submittedOn;
  final String status; // Pending | Under Review | Approved | Rejected
  final String reviewedBy;
  final String? reviewedOn;
  final String? notes;
  final List<TenantDoc> docs;
  const ApprovalRequest({
    required this.id,
    required this.orgName,
    required this.requesterName,
    required this.email,
    required this.phone,
    required this.requestType,
    required this.plan,
    required this.seats,
    required this.submittedOn,
    required this.status,
    required this.reviewedBy,
    this.reviewedOn,
    this.notes,
    required this.docs,
  });
}

final List<ApprovalRequest> approvalRequests = [
  ApprovalRequest(
    id: 'ar1',
    orgName: 'Vidya Mandir Trust',
    requesterName: 'Dr. Ananya Rao',
    email: 'admin@vidyamandir.edu',
    phone: '+91 98765 43210',
    requestType: 'New Tenant',
    plan: 'Enterprise',
    seats: 500,
    submittedOn: '2026-09-04',
    status: 'Pending',
    reviewedBy: '—',
    docs: [
      TenantDoc(name: 'GST_Certificate.pdf', type: 'PDF', size: '2.4 MB', verified: true),
      TenantDoc(name: 'Trust_Registration.pdf', type: 'PDF', size: '1.8 MB', verified: true),
      TenantDoc(name: 'PAN_Card.jpg', type: 'Image', size: '640 KB'),
      TenantDoc(name: 'Address_Proof.pdf', type: 'PDF', size: '1.1 MB'),
    ],
  ),
  ApprovalRequest(
    id: 'ar2',
    orgName: 'BrightMind Academy',
    requesterName: 'Prof. Karthik Iyer',
    email: 'info@brightmind.in',
    phone: '+91 98220 11223',
    requestType: 'New Tenant',
    plan: 'Growth',
    seats: 200,
    submittedOn: '2026-09-05',
    status: 'Under Review',
    reviewedBy: 'Super Admin',
    docs: [
      TenantDoc(name: 'Company_Incorporation.pdf', type: 'PDF', size: '3.1 MB', verified: true),
      TenantDoc(name: 'GST_Certificate.pdf', type: 'PDF', size: '2.0 MB', verified: true),
      TenantDoc(name: 'Director_PAN.pdf', type: 'PDF', size: '890 KB'),
    ],
  ),
  ApprovalRequest(
    id: 'ar3',
    orgName: 'GreenField Institute',
    requesterName: 'Dr. Meera Nair',
    email: 'principal@greenfield.edu',
    phone: '+91 91100 44556',
    requestType: 'Plan Upgrade',
    plan: 'Enterprise',
    seats: 800,
    submittedOn: '2026-08-28',
    status: 'Approved',
    reviewedBy: 'Super Admin',
    reviewedOn: '2026-08-30',
    notes: 'All documents verified. Approved for Enterprise plan.',
    docs: [
      TenantDoc(name: 'Society_Registration.pdf', type: 'PDF', size: '2.6 MB', verified: true),
      TenantDoc(name: '12A_Exemption.pdf', type: 'PDF', size: '1.4 MB', verified: true),
      TenantDoc(name: '80G_Certificate.pdf', type: 'PDF', size: '1.2 MB', verified: true),
    ],
  ),
  ApprovalRequest(
    id: 'ar4',
    orgName: 'CodeCraft Academy',
    requesterName: 'Mr. Arjun Kapoor',
    email: 'hello@codecraft.tech',
    phone: '+91 90090 88776',
    requestType: 'Feature Access',
    plan: 'Growth',
    seats: 250,
    submittedOn: '2026-08-25',
    status: 'Approved',
    reviewedBy: 'Super Admin',
    reviewedOn: '2026-08-27',
    notes: 'Requested access to Bhashini AI translation API. Approved.',
    docs: [
      TenantDoc(name: 'Pvt_Ltd_Certificate.pdf', type: 'PDF', size: '2.2 MB', verified: true),
      TenantDoc(name: 'GST_Registration.pdf', type: 'PDF', size: '1.9 MB', verified: true),
    ],
  ),
  ApprovalRequest(
    id: 'ar5',
    orgName: 'Heritage Learning Hub',
    requesterName: 'Dr. Sushmita Ghosh',
    email: 'contact@heritagehub.in',
    phone: '+91 98300 22110',
    requestType: 'New Tenant',
    plan: 'Starter',
    seats: 50,
    submittedOn: '2026-08-28',
    status: 'Rejected',
    reviewedBy: 'Super Admin',
    reviewedOn: '2026-08-29',
    notes: 'Documents incomplete. Proprietorship proof not verifiable. Please resubmit with valid registration.',
    docs: [
      TenantDoc(name: 'Proprietorship_Proof.pdf', type: 'PDF', size: '1.5 MB', verified: false),
      TenantDoc(name: 'Aadhaar_Card.pdf', type: 'PDF', size: '780 KB', verified: false),
    ],
  ),
  ApprovalRequest(
    id: 'ar6',
    orgName: 'Sunrise Tutorials',
    requesterName: 'Sri. Ramesh Joshi',
    email: 'sunrise.tutorials@gmail.com',
    phone: '+91 94488 33221',
    requestType: 'Document Update',
    plan: 'Starter',
    seats: 75,
    submittedOn: '2026-09-06',
    status: 'Pending',
    reviewedBy: '—',
    docs: [
      TenantDoc(name: 'Shop_Act_License.pdf', type: 'PDF', size: '1.7 MB', verified: true),
      TenantDoc(name: 'PAN_Card.pdf', type: 'PDF', size: '650 KB'),
    ],
  ),
  ApprovalRequest(
    id: 'ar7',
    orgName: 'Vidya Mandir Trust',
    requesterName: 'Dr. Ananya Rao',
    email: 'admin@vidyamandir.edu',
    phone: '+91 98765 43210',
    requestType: 'Plan Upgrade',
    plan: 'Enterprise',
    seats: 600,
    submittedOn: '2026-09-01',
    status: 'Under Review',
    reviewedBy: 'Super Admin',
    docs: [
      TenantDoc(name: 'Updated_GST.pdf', type: 'PDF', size: '2.1 MB', verified: true),
      TenantDoc(name: 'Board_Resolution.pdf', type: 'PDF', size: '1.3 MB'),
    ],
  ),
];

// ============================================================
// Master Admin — Coordinators
// ============================================================

class Coordinator {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String avatar;
  final int coursesCount;
  final int studentsCount;
  final int revenueFromCourses;
  final String status; // Active | On Leave | Suspended
  final String payoutStatus; // Paid | Pending | Processing
  final int salaryAmount;
  final int leavesTaken;
  final int leavesTotal;
  final List<String> courseNames;
  final String joinedOn;
  const Coordinator({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.avatar,
    required this.coursesCount,
    required this.studentsCount,
    required this.revenueFromCourses,
    required this.status,
    required this.payoutStatus,
    required this.salaryAmount,
    required this.leavesTaken,
    required this.leavesTotal,
    required this.courseNames,
    required this.joinedOn,
  });
}

final List<Coordinator> coordinators = [
  Coordinator(
    id: 'co1',
    name: 'Dr. Ananya Rao',
    email: 'ananya.rao@vidyamandir.edu',
    phone: '+91 98765 43210',
    avatar: 'AR',
    coursesCount: 4,
    studentsCount: 342,
    revenueFromCourses: 482000,
    status: 'Active',
    payoutStatus: 'Paid',
    salaryAmount: 85000,
    leavesTaken: 2,
    leavesTotal: 12,
    courseNames: ['Newtonian Mechanics', 'Thermodynamics', 'Optics', 'Modern Physics'],
    joinedOn: '2026-01-15',
  ),
  Coordinator(
    id: 'co2',
    name: 'Prof. Karthik Iyer',
    email: 'karthik.iyer@brightmind.in',
    phone: '+91 98220 11223',
    avatar: 'KI',
    coursesCount: 3,
    studentsCount: 218,
    revenueFromCourses: 318500,
    status: 'Active',
    payoutStatus: 'Pending',
    salaryAmount: 72000,
    leavesTaken: 5,
    leavesTotal: 12,
    courseNames: ['Organic Chemistry', 'Inorganic Chemistry', 'Physical Chemistry'],
    joinedOn: '2026-02-20',
  ),
  Coordinator(
    id: 'co3',
    name: 'Dr. Meera Nair',
    email: 'meera.nair@greenfield.edu',
    phone: '+91 91100 44556',
    avatar: 'MN',
    coursesCount: 2,
    studentsCount: 154,
    revenueFromCourses: 156000,
    status: 'On Leave',
    payoutStatus: 'Processing',
    salaryAmount: 68000,
    leavesTaken: 8,
    leavesTotal: 12,
    courseNames: ['Cell Biology', 'Genetics'],
    joinedOn: '2026-01-08',
  ),
  Coordinator(
    id: 'co4',
    name: 'Sri. Ramesh Joshi',
    email: 'ramesh.joshi@vidyamandir.edu',
    phone: '+91 98300 22110',
    avatar: 'RJ',
    coursesCount: 5,
    studentsCount: 410,
    revenueFromCourses: 520000,
    status: 'Active',
    payoutStatus: 'Paid',
    salaryAmount: 90000,
    leavesTaken: 1,
    leavesTotal: 12,
    courseNames: ['Algebra', 'Calculus', 'Trigonometry', 'Number Theory', 'Statistics'],
    joinedOn: '2026-03-12',
  ),
  Coordinator(
    id: 'co5',
    name: 'Mr. Arjun Kapoor',
    email: 'arjun.kapoor@codecraft.tech',
    phone: '+91 90090 88776',
    avatar: 'AK',
    coursesCount: 3,
    studentsCount: 523,
    revenueFromCourses: 645000,
    status: 'Active',
    payoutStatus: 'Pending',
    salaryAmount: 95000,
    leavesTaken: 3,
    leavesTotal: 12,
    courseNames: ['Python Programming', 'Web Development', 'Data Structures'],
    joinedOn: '2026-02-15',
  ),
  Coordinator(
    id: 'co6',
    name: 'Dr. Sushmita Ghosh',
    email: 'sushmita.ghosh@heritagehub.in',
    phone: '+91 94488 33221',
    avatar: 'SG',
    coursesCount: 2,
    studentsCount: 287,
    revenueFromCourses: 218000,
    status: 'Active',
    payoutStatus: 'Paid',
    salaryAmount: 78000,
    leavesTaken: 0,
    leavesTotal: 12,
    courseNames: ['Indian History', 'World History'],
    joinedOn: '2026-04-05',
  ),
];

// ============================================================
// Master Admin — Expenses Data (for Analytics)
// ============================================================

class ExpenseItem {
  final String label;
  final int amount;
  final double percentage;
  final Color color;
  const ExpenseItem({required this.label, required this.amount, required this.percentage, required this.color});
}

final List<ExpenseItem> expenses = [
  ExpenseItem(label: 'Coordinator Salaries', amount: 488000, percentage: 52.1, color: const Color(0xFF818CF8)),
  ExpenseItem(label: 'Platform Infrastructure', amount: 185000, percentage: 19.8, color: const Color(0xFF10B981)),
  ExpenseItem(label: 'Content Creation', amount: 124000, percentage: 13.2, color: const Color(0xFFF59E0B)),
  ExpenseItem(label: 'Bhashini AI Services', amount: 68000, percentage: 7.3, color: const Color(0xFFEC4899)),
  ExpenseItem(label: 'Marketing & Sales', amount: 42000, percentage: 4.5, color: const Color(0xFF0EA5E9)),
  ExpenseItem(label: 'Miscellaneous', amount: 29000, percentage: 3.1, color: const Color(0xFF8B5CF6)),
];

// ============================================================
// Coordinator — Assigned Courses with videos, materials, students
// ============================================================

class AssignedCourse {
  final String id;
  final String title;
  final String category;
  final int videoCount;
  final int totalVideos;
  final int studentsCount;
  final int activeStudents;
  final int avgProgress;
  final int testSeriesCount;
  final List<CourseMaterial> materials;
  final List<StudentProgress> students;
  final List<TestSeriesInfo> testSeries;
  final String emoji;
  const AssignedCourse({
    required this.id,
    required this.title,
    required this.category,
    required this.videoCount,
    required this.totalVideos,
    required this.studentsCount,
    required this.activeStudents,
    required this.avgProgress,
    required this.testSeriesCount,
    required this.materials,
    required this.students,
    required this.testSeries,
    required this.emoji,
  });
}

class CourseMaterial {
  final String id;
  final String title;
  final String type; // pdf, video, photo, notes, assignment, test
  final String size;
  final String uploadedOn;
  final int downloads;
  final String? externalUrl;
  final String? storagePath;
  final String? mimeType;
  final int? sizeBytes;
  const CourseMaterial({
    required this.id,
    required this.title,
    required this.type,
    required this.size,
    required this.uploadedOn,
    required this.downloads,
    this.externalUrl,
    this.storagePath,
    this.mimeType,
    this.sizeBytes,
  });
}

class StudentProgress {
  final String id;
  final String name;
  final String avatar;
  final int progress;
  final int testsCompleted;
  final int avgScore;
  final String lastActive;
  final String status; // Active | Inactive | At Risk
  const StudentProgress({required this.id, required this.name, required this.avatar, required this.progress, required this.testsCompleted, required this.avgScore, required this.lastActive, required this.status});
}

class TestSeriesInfo {
  final String id;
  final String title;
  final int questions;
  final String duration;
  final String scheduledOn;
  final int attempts;
  final String status; // draft | scheduled | live | completed
  final double avgScore;
  final String? resourceUrl;
  final String? storagePath;
  const TestSeriesInfo({
    required this.id,
    required this.title,
    required this.questions,
    required this.duration,
    required this.scheduledOn,
    required this.attempts,
    required this.status,
    required this.avgScore,
    this.resourceUrl,
    this.storagePath,
  });
}

final List<AssignedCourse> assignedCourses = [
  AssignedCourse(
    id: 'ac1',
    title: 'Newtonian Mechanics in Motion',
    category: 'Physics',
    videoCount: 28,
    totalVideos: 42,
    studentsCount: 342,
    activeStudents: 287,
    avgProgress: 68,
    testSeriesCount: 4,
    emoji: '🍎',
    materials: [
      CourseMaterial(id: 'm1', title: 'Laws of Motion — Complete Notes', type: 'pdf', size: '4.2 MB', uploadedOn: '2026-09-01', downloads: 287),
      CourseMaterial(id: 'm2', title: 'Gravitation Lecture Video', type: 'video', size: '285 MB', uploadedOn: '2026-09-03', downloads: 254),
      CourseMaterial(id: 'm3', title: 'Work-Energy Problem Set', type: 'assignment', size: '1.1 MB', uploadedOn: '2026-08-29', downloads: 198),
      CourseMaterial(id: 'm4', title: 'Rotational Dynamics Quick Revision', type: 'notes', size: '890 KB', uploadedOn: '2026-08-25', downloads: 312),
    ],
    students: [
      StudentProgress(id: 'sp1', name: 'Aarav Patel', avatar: 'AP', progress: 78, testsCompleted: 12, avgScore: 86, lastActive: '2h ago', status: 'Active'),
      StudentProgress(id: 'sp2', name: 'Diya Sharma', avatar: 'DS', progress: 92, testsCompleted: 14, avgScore: 94, lastActive: '30m ago', status: 'Active'),
      StudentProgress(id: 'sp3', name: 'Vihaan Reddy', avatar: 'VR', progress: 45, testsCompleted: 7, avgScore: 64, lastActive: '3d ago', status: 'At Risk'),
      StudentProgress(id: 'sp4', name: 'Anaya Singh', avatar: 'AS', progress: 88, testsCompleted: 13, avgScore: 89, lastActive: '4h ago', status: 'Active'),
      StudentProgress(id: 'sp5', name: 'Arjun Nair', avatar: 'AN', progress: 65, testsCompleted: 10, avgScore: 72, lastActive: '1d ago', status: 'Active'),
      StudentProgress(id: 'sp6', name: 'Saanvi Iyer', avatar: 'SI', progress: 95, testsCompleted: 14, avgScore: 97, lastActive: '1h ago', status: 'Active'),
      StudentProgress(id: 'sp7', name: 'Reyansh Gupta', avatar: 'RG', progress: 32, testsCompleted: 5, avgScore: 58, lastActive: '5d ago', status: 'At Risk'),
      StudentProgress(id: 'sp8', name: 'Ishita Verma', avatar: 'IV', progress: 58, testsCompleted: 9, avgScore: 75, lastActive: '2d ago', status: 'Active'),
    ],
    testSeries: [
      TestSeriesInfo(id: 'ts1', title: 'Mechanics Mock Test — Full Syllabus', questions: 60, duration: '180 min', scheduledOn: 'Sep 18, 10:00 AM', attempts: 287, status: 'scheduled', avgScore: 0),
      TestSeriesInfo(id: 'ts2', title: 'Laws of Motion Quiz', questions: 30, duration: '45 min', scheduledOn: 'Sep 05, 2:00 PM', attempts: 312, status: 'completed', avgScore: 78.5),
      TestSeriesInfo(id: 'ts3', title: 'Gravitation Quick Test', questions: 20, duration: '30 min', scheduledOn: 'Sep 12, 11:00 AM', attempts: 0, status: 'draft', avgScore: 0),
      TestSeriesInfo(id: 'ts4', title: 'Oscillations Practice Set', questions: 40, duration: '90 min', scheduledOn: 'Sep 02, 4:00 PM', attempts: 265, status: 'completed', avgScore: 82.1),
    ],
  ),
  AssignedCourse(
    id: 'ac2',
    title: 'Thermodynamics & Heat',
    category: 'Physics',
    videoCount: 18,
    totalVideos: 30,
    studentsCount: 218,
    activeStudents: 195,
    avgProgress: 54,
    testSeriesCount: 2,
    emoji: '🔥',
    materials: [
      CourseMaterial(id: 'm5', title: 'Thermodynamics Laws — Notes', type: 'pdf', size: '3.8 MB', uploadedOn: '2026-08-20', downloads: 165),
      CourseMaterial(id: 'm6', title: 'Heat Transfer Video Lecture', type: 'video', size: '320 MB', uploadedOn: '2026-08-22', downloads: 142),
      CourseMaterial(id: 'm7', title: 'Calorimetry Problems', type: 'assignment', size: '950 KB', uploadedOn: '2026-08-18', downloads: 98),
    ],
    students: [
      StudentProgress(id: 'sp9', name: 'Kabir Malhotra', avatar: 'KM', progress: 81, testsCompleted: 12, avgScore: 83, lastActive: '6h ago', status: 'Active'),
      StudentProgress(id: 'sp10', name: 'Myra Krishnan', avatar: 'MK', progress: 67, testsCompleted: 10, avgScore: 78, lastActive: '1d ago', status: 'Active'),
      StudentProgress(id: 'sp11', name: 'Vivaan Agarwal', avatar: 'VA', progress: 42, testsCompleted: 6, avgScore: 61, lastActive: '4d ago', status: 'At Risk'),
      StudentProgress(id: 'sp12', name: 'Anvi Desai', avatar: 'AD', progress: 89, testsCompleted: 13, avgScore: 91, lastActive: '1h ago', status: 'Active'),
    ],
    testSeries: [
      TestSeriesInfo(id: 'ts5', title: 'Thermodynamics Full Test', questions: 50, duration: '120 min', scheduledOn: 'Sep 20, 10:00 AM', attempts: 0, status: 'scheduled', avgScore: 0),
      TestSeriesInfo(id: 'ts6', title: 'Heat Transfer Quiz', questions: 25, duration: '40 min', scheduledOn: 'Aug 28, 3:00 PM', attempts: 195, status: 'completed', avgScore: 75.3),
    ],
  ),
  AssignedCourse(
    id: 'ac3',
    title: 'Optics & Wave Physics',
    category: 'Physics',
    videoCount: 15,
    totalVideos: 25,
    studentsCount: 156,
    activeStudents: 134,
    avgProgress: 48,
    testSeriesCount: 1,
    emoji: '🌊',
    materials: [
      CourseMaterial(id: 'm8', title: 'Optics Fundamentals — Notes', type: 'pdf', size: '2.9 MB', uploadedOn: '2026-08-15', downloads: 112),
      CourseMaterial(id: 'm9', title: 'Wave Motion Video', type: 'video', size: '245 MB', uploadedOn: '2026-08-17', downloads: 98),
    ],
    students: [
      StudentProgress(id: 'sp13', name: 'Riya Bhatt', avatar: 'RB', progress: 72, testsCompleted: 8, avgScore: 79, lastActive: '3h ago', status: 'Active'),
      StudentProgress(id: 'sp14', name: 'Arav Thakur', avatar: 'AT', progress: 55, testsCompleted: 7, avgScore: 68, lastActive: '2d ago', status: 'Active'),
      StudentProgress(id: 'sp15', name: 'Navya Reddy', avatar: 'NR', progress: 38, testsCompleted: 4, avgScore: 52, lastActive: '6d ago', status: 'At Risk'),
    ],
    testSeries: [
      TestSeriesInfo(id: 'ts7', title: 'Optics Practice Test', questions: 35, duration: '60 min', scheduledOn: 'Sep 15, 2:00 PM', attempts: 0, status: 'draft', avgScore: 0),
    ],
  ),
  AssignedCourse(
    id: 'ac4',
    title: 'Modern Physics',
    category: 'Physics',
    videoCount: 8,
    totalVideos: 20,
    studentsCount: 124,
    activeStudents: 98,
    avgProgress: 35,
    testSeriesCount: 1,
    emoji: '⚛️',
    materials: [
      CourseMaterial(id: 'm10', title: 'Quantum Mechanics Intro', type: 'pdf', size: '3.2 MB', uploadedOn: '2026-09-01', downloads: 78),
      CourseMaterial(id: 'm11', title: 'Nuclear Physics Notes', type: 'notes', size: '1.4 MB', uploadedOn: '2026-09-03', downloads: 65),
    ],
    students: [
      StudentProgress(id: 'sp16', name: 'Ira Joshi', avatar: 'IJ', progress: 62, testsCompleted: 6, avgScore: 74, lastActive: '5h ago', status: 'Active'),
      StudentProgress(id: 'sp17', name: 'Dev Patel', avatar: 'DP', progress: 28, testsCompleted: 3, avgScore: 48, lastActive: '1w ago', status: 'At Risk'),
    ],
    testSeries: [
      TestSeriesInfo(id: 'ts8', title: 'Modern Physics Quiz', questions: 20, duration: '30 min', scheduledOn: 'Sep 22, 11:00 AM', attempts: 0, status: 'scheduled', avgScore: 0),
    ],
  ),
];

// ============================================================
// Coordinator — Payout / Salary data
// ============================================================

class PayoutRecord {
  final String id;
  final String month;
  final int amount;
  final String status; // Paid | Pending | Processing
  final String paidOn;
  final String? remarks;
  const PayoutRecord({required this.id, required this.month, required this.amount, required this.status, required this.paidOn, this.remarks});
}

final List<PayoutRecord> payoutHistory = [
  PayoutRecord(id: 'p1', month: 'September 2026', amount: 85000, status: 'Processing', paidOn: '—', remarks: 'Will be credited by Sep 15'),
  PayoutRecord(id: 'p2', month: 'August 2026', amount: 85000, status: 'Paid', paidOn: 'Aug 15, 2026'),
  PayoutRecord(id: 'p3', month: 'July 2026', amount: 82000, status: 'Paid', paidOn: 'Jul 15, 2026', remarks: 'Includes ₹3000 bonus for top enrollment'),
  PayoutRecord(id: 'p4', month: 'June 2026', amount: 80000, status: 'Paid', paidOn: 'Jun 15, 2026'),
  PayoutRecord(id: 'p5', month: 'May 2026', amount: 78000, status: 'Paid', paidOn: 'May 15, 2026'),
  PayoutRecord(id: 'p6', month: 'April 2026', amount: 75000, status: 'Paid', paidOn: 'Apr 15, 2026'),
];

// ============================================================
// Coordinator — Live Workshops
// ============================================================

class LiveWorkshop {
  final String id;
  final String title;
  final String scheduledOn;
  final String duration;
  final int registered;
  final String status; // upcoming | live | completed | draft
  final String? recordingUrl;
  const LiveWorkshop({required this.id, required this.title, required this.scheduledOn, required this.duration, required this.registered, required this.status, this.recordingUrl});
}

final List<LiveWorkshop> liveWorkshops = [
  LiveWorkshop(id: 'lw1', title: 'Mechanics Doubt Session', scheduledOn: 'Sep 16, 5:00 PM', duration: '90 min', registered: 287, status: 'upcoming'),
  LiveWorkshop(id: 'lw2', title: 'Thermodynamics Live Workshop', scheduledOn: 'Sep 18, 7:00 PM', duration: '120 min', registered: 195, status: 'upcoming'),
  LiveWorkshop(id: 'lw3', title: 'Optics — Ray Diagrams Live', scheduledOn: 'Sep 05, 6:00 PM', duration: '60 min', registered: 134, status: 'live'),
  LiveWorkshop(id: 'lw4', title: 'Modern Physics Q&A', scheduledOn: 'Aug 28, 5:00 PM', duration: '90 min', registered: 98, status: 'completed', recordingUrl: 'available'),
  LiveWorkshop(id: 'lw5', title: 'JEE Physics Strategy Session', scheduledOn: 'Sep 25, 8:00 PM', duration: '120 min', registered: 0, status: 'draft'),
];


