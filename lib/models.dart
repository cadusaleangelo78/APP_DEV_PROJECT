class TrackFlowUser {
  const TrackFlowUser({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    this.phone = '',
    this.profilePicture,
  });

  final int id;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final String? profilePicture;

  factory TrackFlowUser.fromJson(Map<String, dynamic> json) => TrackFlowUser(
        id: json['id'] as int,
        fullName: json['fullName'] as String,
        username: json['username'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String? ?? '',
        profilePicture: json['profilePicture'] as String?,
      );
}

class TrackFlowWallet {
  const TrackFlowWallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.initialBalance,
    this.bankName = '',
    this.cardholderName = '',
    this.cardColor = '#347F71',
    this.createdAt,
    this.lastFour,
  });

  final int id;
  final String name;
  final String type;
  final int balance;
  final int initialBalance;
  final String bankName;
  final String cardholderName;
  final String cardColor;
  final String? createdAt;
  final String? lastFour;

  factory TrackFlowWallet.fromJson(Map<String, dynamic> json) =>
      TrackFlowWallet(
        id: json['id'] as int,
        name: json['name'] as String,
        type: json['type'] as String,
        balance: json['balance'] as int,
        initialBalance: json['initialBalance'] as int,
        bankName: json['bankName'] as String? ?? json['name'] as String,
        cardholderName: json['cardholderName'] as String? ?? '',
        cardColor: json['cardColor'] as String? ?? '#347F71',
        createdAt: json['createdAt'] as String?,
        lastFour: json['lastFour'] as String?,
      );
}

class TrackFlowTransaction {
  const TrackFlowTransaction({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    required this.description,
    required this.date,
    required this.category,
    required this.walletName,
  });

  final int id;
  final int walletId;
  final String type;
  final int amount;
  final String description;
  final String date;
  final String category;
  final String walletName;

  factory TrackFlowTransaction.fromJson(Map<String, dynamic> json) =>
      TrackFlowTransaction(
        id: json['id'] as int,
        walletId: json['walletId'] as int,
        type: json['type'] as String,
        amount: json['amount'] as int,
        description: json['description'] as String,
        date: json['date'] as String,
        category: json['category'] as String,
        walletName: json['walletName'] as String,
      );
}
