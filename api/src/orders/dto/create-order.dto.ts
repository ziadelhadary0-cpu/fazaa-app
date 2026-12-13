export class CreateOrderDto {
  serviceId: string;
  pickupLat: number;
  pickupLng: number;
  dropLat: number;
  dropLng: number;
}