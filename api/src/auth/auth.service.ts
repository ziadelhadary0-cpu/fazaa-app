import { Injectable, ConflictException, UnauthorizedException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';

@Injectable()
export class AuthService {
  constructor(
    private prisma: PrismaService,
    private jwtService: JwtService
  ) {}

  async register(data: any) {
    const existingUser = await this.prisma.user.findUnique({
      where: { phone: data.phone },
    });

    if (existingUser) {
      throw new ConflictException('Phone number already exists');
    }

    const hashedPassword = await bcrypt.hash(data.password, 10);
    const user = await this.prisma.user.create({
      data: {
        name: data.name,
        phone: data.phone,
        password: hashedPassword,
        role: data.role || 'CUSTOMER',
      },
    });

    const { password, ...result } = user;
    return result;
  }

  // دالة تسجيل الدخول الجديدة
  async login(data: any) {
    // 1. ندور على المستخدم برقم الهاتف
    const user = await this.prisma.user.findUnique({
      where: { phone: data.phone },
    });

    if (!user) {
      throw new UnauthorizedException('Invalid phone or password');
    }

    // 2. نقارن الباسورد اللي دخلناه بالباسورد المشفر في الداتابيز
    const isMatch = await bcrypt.compare(data.password, user.password);
    if (!isMatch) {
      throw new UnauthorizedException('Invalid phone or password');
    }

    // 3. نعمل التوكن (بطاقة الهوية)
    const payload = { sub: user.id, phone: user.phone, role: user.role };
    
    return {
      message: 'Login successful',
      access_token: this.jwtService.sign(payload),
      user: { id: user.id, name: user.name, phone: user.phone, role: user.role }
    };
  }
}