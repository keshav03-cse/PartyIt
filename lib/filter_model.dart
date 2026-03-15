class PartyFilter {
  String? entryType; // "Free" or "Paid"
  double? minPrice;
  double? maxPrice;
  DateTime? date;
  String? timeSlot; // morning, evening, night
  String? size;     // small, medium, large

  PartyFilter({
    this.entryType,
    this.minPrice,
    this.maxPrice,
    this.date,
    this.timeSlot,
    this.size,
  });
  bool get hasAny =>
      entryType != null || minPrice != null || maxPrice != null || date != null;
}
