/// Vínculo de servicio ofrecido por un especialista y su tarifa propia opcional.
class OfferedService {
  const OfferedService({
    required this.serviceId,
    this.priceOverride,
  });

  final String serviceId;
  final double? priceOverride;
}
