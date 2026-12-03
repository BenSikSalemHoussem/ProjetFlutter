/// One cart line. The price is a DISPLAY snapshot taken when the meal was
/// added: the worker recomputes the real total from Firestore at checkout.
class CartItem {
  const CartItem({required this.mealId, required this.name, required this.unitPriceMillimes, required this.qty});

  final String mealId;

  /// Meal id is enough to show the localized name from MenuProvider; this
  /// English name is the fallback when the meal left the menu.
  final String name;
  final int unitPriceMillimes;
  final int qty;

  int get lineTotal => unitPriceMillimes * qty;

  CartItem copyWith({String? name, int? unitPriceMillimes, int? qty}) => CartItem(
        mealId: mealId,
        name: name ?? this.name,
        unitPriceMillimes: unitPriceMillimes ?? this.unitPriceMillimes,
        qty: qty ?? this.qty,
      );

  Map<String, Object?> toRow(String uid) =>
      {'uid': uid, 'meal_id': mealId, 'name': name, 'unit_price': unitPriceMillimes, 'qty': qty};

  factory CartItem.fromRow(Map<String, Object?> row) => CartItem(
        mealId: row['meal_id']! as String,
        name: row['name']! as String,
        unitPriceMillimes: row['unit_price']! as int,
        qty: row['qty']! as int,
      );
}
