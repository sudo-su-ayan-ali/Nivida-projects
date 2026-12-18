enum PredictionStatus {
  active,
  locked,
  resultPending,
  resultDeclared,
  completed;

  String get label {
    switch (this) {
      case PredictionStatus.active:
        return 'Active';
      case PredictionStatus.locked:
        return 'Locked';
      case PredictionStatus.resultPending:
        return 'Result Pending';
      case PredictionStatus.resultDeclared:
        return 'Result Declared';
      case PredictionStatus.completed:
        return 'Completed';
    }
  }
}

class PredictionOption {
  final String id;
  final String label;
  final String text;
  final int votesCount;

  const PredictionOption({
    required this.id,
    required this.label,
    required this.text,
    this.votesCount = 0,
  });

  PredictionOption copyWith({int? votesCount}) {
    return PredictionOption(
      id: id,
      label: label,
      text: text,
      votesCount: votesCount ?? this.votesCount,
    );
  }
}

class MomentPrediction {
  final String id;
  final String creatorName;
  final String question;
  final String? mediaUrl;
  final List<PredictionOption> options;
  final int entryAmount;
  final int? maxParticipants;
  final DateTime startsAt;
  final DateTime closesAt;
  final PredictionStatus status;
  final String? winningOptionId;
  final String? userSelectedOptionId;
  final int? userRank;
  final int userRewardPoints;

  const MomentPrediction({
    required this.id,
    required this.creatorName,
    required this.question,
    this.mediaUrl,
    required this.options,
    required this.entryAmount,
    this.maxParticipants,
    required this.startsAt,
    required this.closesAt,
    required this.status,
    this.winningOptionId,
    this.userSelectedOptionId,
    this.userRank,
    this.userRewardPoints = 0,
  });

  int get totalParticipants =>
      options.fold<int>(0, (sum, o) => sum + o.votesCount);

  int get totalPool => totalParticipants * entryAmount;

  bool get hasParticipated => userSelectedOptionId != null;

  bool get isLocked =>
      status != PredictionStatus.active || DateTime.now().isAfter(closesAt);

  PredictionStatus get effectiveStatus {
    if (status == PredictionStatus.active && DateTime.now().isAfter(closesAt)) {
      return PredictionStatus.locked;
    }
    return status;
  }

  MomentPrediction copyWith({
    List<PredictionOption>? options,
    PredictionStatus? status,
    String? winningOptionId,
    String? userSelectedOptionId,
    int? userRank,
    int? userRewardPoints,
  }) {
    return MomentPrediction(
      id: id,
      creatorName: creatorName,
      question: question,
      mediaUrl: mediaUrl,
      options: options ?? this.options,
      entryAmount: entryAmount,
      maxParticipants: maxParticipants,
      startsAt: startsAt,
      closesAt: closesAt,
      status: status ?? this.status,
      winningOptionId: winningOptionId ?? this.winningOptionId,
      userSelectedOptionId: userSelectedOptionId ?? this.userSelectedOptionId,
      userRank: userRank ?? this.userRank,
      userRewardPoints: userRewardPoints ?? this.userRewardPoints,
    );
  }
}

class WalletTransaction {
  final String id;
  final String type; // entry_debit, reward_credit, conversion, withdrawal, bonus
  final String description;
  final int pointsDelta;
  final double inrDelta;
  final DateTime createdAt;

  const WalletTransaction({
    required this.id,
    required this.type,
    required this.description,
    this.pointsDelta = 0,
    this.inrDelta = 0,
    required this.createdAt,
  });
}

class WithdrawalRequest {
  final String id;
  final double amountInr;
  final String method;
  final String status; // pending, completed, failed
  final DateTime createdAt;

  const WithdrawalRequest({
    required this.id,
    required this.amountInr,
    required this.method,
    required this.status,
    required this.createdAt,
  });
}
