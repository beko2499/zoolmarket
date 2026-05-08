export interface User {
    uid: string;
    email: string;
    name?: string;
    phone?: string;
    role: 'user' | 'merchant' | 'courier';
    accountStatus: 'guest' | 'pending' | 'approved' | 'rejected' | 'banned';
    city?: string;
    walletBalance: number;
    lockedAmount: number;
    profileImage?: string;
    createdAt: Date;
    isVerified: boolean;
    merchantInfo?: MerchantInfo;
    courierInfo?: CourierInfo;
}

export interface MerchantInfo {
    storeName: string;
    storeDescription?: string;
    storeAddress?: string;
    idCardImage?: string;
    businessType?: string;
    coverImage?: string;
    latitude?: number;
    longitude?: number;
    rating: number;
    totalOrders: number;
}

export interface CourierInfo {
    vehicleType?: string;
    vehiclePlate?: string;
    vehicleColor?: string;
    vehicleModel?: string;
    licenseImage?: string;
    licenseBackImage?: string;
    vehicleImage?: string;
    vehicleImage2?: string;
    vehicleImage3?: string;
    vehicleImage4?: string;
    vehicleRegImage?: string;
    idCardImage?: string;
    idCardBackImage?: string;
    selfieImage?: string;
    workCity: string;
    address?: string;
    rating: number;
    totalDeliveries: number;
    isAvailable: boolean;
}

export interface Order {
    id: string;
    userId: string;
    userName?: string;
    merchantId: string;
    merchantName: string;
    courierId?: string;
    courierName?: string;
    items: OrderItem[];
    subtotal: number;
    deliveryFee: number;
    total: number;
    status: OrderStatus;
    paymentMethod: string;
    createdAt: Date;
}

export interface OrderItem {
    productId: string;
    productName: string;
    quantity: number;
    price: number;
}

export type OrderStatus =
    | 'pending'
    | 'paid'
    | 'preparing'
    | 'ready'
    | 'picked_up'
    | 'on_the_way'
    | 'delivered'
    | 'cancelled';

export interface Report {
    id: string;
    userId: string;
    userName?: string;
    type: string;
    description: string;
    orderId?: string;
    status: 'open' | 'in_progress' | 'resolved' | 'closed';
    createdAt: Date;
}
