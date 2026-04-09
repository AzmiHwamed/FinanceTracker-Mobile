class Depense {
  final String id;
  final String description;
  final double montant;
  final String categorie;
  final DateTime date;
  final String paiement;
  final String notes;

  const Depense({
    required this.id,
    required this.description,
    required this.montant,
    required this.categorie,
    required this.date,
    required this.paiement,
    this.notes = '',
  });

  Depense copyWith({
    String? id,
    String? description,
    double? montant,
    String? categorie,
    DateTime? date,
    String? paiement,
    String? notes,
  }) {
    return Depense(
      id: id ?? this.id,
      description: description ?? this.description,
      montant: montant ?? this.montant,
      categorie: categorie ?? this.categorie,
      date: date ?? this.date,
      paiement: paiement ?? this.paiement,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'montant': montant,
        'categorie': categorie,
        'date': date.toIso8601String(),
        'paiement': paiement,
        'notes': notes,
      };

  factory Depense.fromJson(Map<String, dynamic> json) => Depense(
        id: json['id'].toString(),
        description: json['description'] as String,
        montant: double.parse(json['montant'].toString()),
        categorie: json['categorie'] as String,
        date: DateTime.parse(json['date'] as String),
        paiement: json['paiement'] as String? ?? 'Carte',
        notes: json['notes'] as String? ?? '',
      );
}