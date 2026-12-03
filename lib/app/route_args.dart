/// Typed route arguments ("passing arguments" requirement).
class MealArgs {
  const MealArgs(this.mealId, {this.heroTag});
  final String mealId;

  /// Tag of the picture on the previous screen, so the Hero animation flies.
  final String? heroTag;
}

class OrderArgs {
  const OrderArgs(this.orderId);
  final String orderId;
}
