import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class ProvidersService {
  constructor(private prisma: PrismaService) {}

  async becomeProvider(userId: string, vehicleType: string) {
    return this.prisma.provider.create({
      data: { userId: userId, vehicleType: vehicleType },
    });
  }

  async getPendingOrders() {
    return this.prisma.order.findMany({
      where: { status: 'PENDING' },
      include: {
        service: true,
        customer: { select: { name: true, phone: true } },
      },
    });
  }

  // الدالة دي اتعدلت عشان تبعت إشعار للعميل لما السائق يقبل
  async acceptOrder(orderId: string, userId: string) {
    const provider = await this.prisma.provider.findUnique({ 
      where: { userId: userId },
      include: { user: true } // ضفنا دي عشان نجيب اسم السائق للإشعار
    });
    
    if (!provider) throw new NotFoundException('Provider profile not found');

    const order = await this.prisma.order.update({
      where: { id: orderId },
      data: { status: 'ACCEPTED', providerId: provider.id },
    });

    // إنشاء الإشعار للعميل
    await this.prisma.notification.create({
      data: {
        userId: order.customerId,
        title: 'Driver Found!',
        message: `${provider.user.name} accepted your request and is on the way.`,
      },
    });

    return order;
  }

  async completeOrder(orderId: string, userId: string) {
    const provider = await this.prisma.provider.findUnique({ where: { userId: userId } });
    if (!provider) throw new NotFoundException('Provider profile not found');

    return this.prisma.order.update({
      where: { id: orderId },
      data: { status: 'COMPLETED' },
    });
  }

  async getActiveOrders(userId: string) {
    const provider = await this.prisma.provider.findUnique({ where: { userId: userId } });
    if (!provider) throw new NotFoundException('Provider profile not found');

    return this.prisma.order.findMany({
      where: { providerId: provider.id, status: 'ACCEPTED' },
      include: {
        service: true,
        customer: { select: { name: true, phone: true } },
      },
    });
  }

  async findAllProviders() {
    return this.prisma.provider.findMany({
      include: {
        user: { select: { name: true, phone: true } },
      },
    });
  }

  async getCompletedOrders(userId: string) {
    const provider = await this.prisma.provider.findUnique({ where: { userId: userId } });
    if (!provider) throw new NotFoundException('Provider profile not found');

    return this.prisma.order.findMany({
      where: { providerId: provider.id, status: 'COMPLETED' },
      include: { service: true },
      orderBy: { createdAt: 'desc' },
    });
  }

  async updateLocation(userId: string, lat: number, lng: number) {
    const provider = await this.prisma.provider.findUnique({ where: { userId: userId } });
    if (!provider) throw new NotFoundException('Provider not found');

    return this.prisma.provider.update({
      where: { id: provider.id },
      data: { currentLat: lat, currentLng: lng },
    });
  }
}