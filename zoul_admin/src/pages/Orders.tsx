import { useState, useEffect } from 'react';
import { api } from '../lib/api';
import { Package, Search, Eye, X, User, Store, Clock, DollarSign, MapPin, Filter, Star, Bike, Phone, ExternalLink, Navigation, Hash, CreditCard, Truck } from 'lucide-react';

interface OrderItem {
    productId: string;
    productName: string;
    productImage?: string;
    quantity: number;
    price: number;
    note?: string;
}

interface OrderData {
    id: string;
    orderId: string;
    userId: string;
    merchantId: string;
    courierId?: string;
    userName?: string;
    userPhone?: string;
    merchantName?: string;
    merchantPhone?: string;
    merchantAddress?: string;
    courierName?: string;
    courierPhone?: string;
    courierVehicle?: string;
    items: OrderItem[];
    totalPrice: number;
    negotiatedPrice?: number;
    deliveryPrice?: number;
    status: string;
    courierRating?: number | null;
    isPrepared?: boolean;
    createdAt: Date;
    paidAt?: Date;
    deliveredAt?: Date;
    type: 'order' | 'shipment';
    shipmentDescription?: string;
    shipmentSize?: string;
    shipmentImage?: string;
    pickupAddress?: string;
    pickupCity?: string;
    deliveryAddress?: string;
    deliveryCity?: string;
    pickupLatitude?: number;
    pickupLongitude?: number;
    deliveryLatitude?: number;
    deliveryLongitude?: number;
    proposedPrice?: number;
    agreedPrice?: number;
    deliveryInfo?: {
        city?: string;
        address?: string;
        description?: string;
        phone?: string;
        latitude?: number;
        longitude?: number;
        merchantLatitude?: number;
        merchantLongitude?: number;
        distance?: number;
        proposedPrice?: number;
        agreedPrice?: number;
        isPublished?: boolean;
    };
}

const statusColors: { [key: string]: string } = {
    pending: '#f59e0b',
    paid: '#3b82f6',
    pickup: '#8b5cf6',
    preparing: '#f97316',
    ready: '#06b6d4',
    delivering: '#6366f1',
    onTheWay: '#6366f1',
    delivered: '#22c55e',
    cancelled: '#ef4444',
};

const statusNames: { [key: string]: string } = {
    pending: 'قيد الانتظار',
    paid: 'مدفوع',
    pickup: 'جاهز للاستلام',
    preparing: 'قيد التحضير',
    ready: 'جاهز',
    delivering: 'جاري التوصيل',
    onTheWay: 'في الطريق',
    delivered: 'تم التسليم',
    cancelled: 'ملغي',
    accepted: 'مقبول',
    picked_up: 'تم الاستلام',
};

const vehicleNames: { [key: string]: string } = {
    car: '🚗 سيارة',
    motorcycle: '🏍️ دراجة نارية',
    tuk_tuk: '🛺 توك توك',
};

const sectionStyle = {
    background: '#f9fafb',
    borderRadius: 12,
    padding: '16px 20px',
    marginBottom: 16,
    border: '1px solid #eef0f2',
};

const sectionTitleStyle = {
    fontSize: 15,
    fontWeight: 700 as const,
    color: '#1a1a2e',
    marginBottom: 12,
    display: 'flex' as const,
    alignItems: 'center' as const,
    gap: 8,
    borderBottom: '2px solid #e8e8e8',
    paddingBottom: 8,
};

const infoRowStyle = {
    display: 'flex' as const,
    justifyContent: 'space-between' as const,
    padding: '8px 0',
    borderBottom: '1px solid #f0f0f0',
    fontSize: 14,
    alignItems: 'center' as const,
};

export default function Orders() {
    const [orders, setOrders] = useState<OrderData[]>([]);
    const [loading, setLoading] = useState(true);
    const [selectedOrder, setSelectedOrder] = useState<OrderData | null>(null);
    const [searchQuery, setSearchQuery] = useState('');
    const [statusFilter, setStatusFilter] = useState('all');
    const [typeFilter, setTypeFilter] = useState<'all' | 'order' | 'shipment'>('all');
    const [page, setPage] = useState(1);
    const [hasMore, setHasMore] = useState(true);

    const loadOrders = async (reset = false) => {
        setLoading(true);
        try {
            const currentPage = reset ? 1 : page;
            let allItems: OrderData[] = [];

            // Fetch orders
            if (typeFilter === 'all' || typeFilter === 'order') {
                const data = await api.get(`/admin/orders?status=${statusFilter}&page=${currentPage}&limit=20`);
                if (data.success) {
                    const ordersData: OrderData[] = data.orders.map((o: any) => ({
                        id: o._id,
                        orderId: o.orderId || o._id.slice(0, 8).toUpperCase(),
                        userId: o.userId,
                        merchantId: o.merchantId,
                        courierId: o.courierId,
                        userName: o.userName || 'غير معروف',
                        userPhone: o.userPhone || '',
                        merchantName: o.merchantName || 'غير معروف',
                        merchantPhone: o.merchantPhone || '',
                        merchantAddress: o.merchantAddress || '',
                        courierName: o.courierName || '',
                        courierPhone: o.courierPhone || '',
                        courierVehicle: o.courierVehicle || '',
                        items: o.items || [],
                        totalPrice: o.totalPrice || 0,
                        negotiatedPrice: o.negotiatedPrice,
                        deliveryPrice: o.deliveryPrice,
                        status: o.status || 'pending',
                        courierRating: o.courierRating || null,
                        isPrepared: o.isPrepared || false,
                        createdAt: new Date(o.createdAt),
                        paidAt: o.paidAt ? new Date(o.paidAt) : undefined,
                        deliveredAt: o.deliveredAt ? new Date(o.deliveredAt) : undefined,
                        deliveryInfo: o.deliveryInfo,
                        type: 'order' as const,
                    }));
                    allItems = [...allItems, ...ordersData];
                    setHasMore(data.hasMore);
                }
            }

            // Fetch shipments
            if (typeFilter === 'all' || typeFilter === 'shipment') {
                const sData = await api.get(`/admin/shipments?status=${statusFilter}&page=${currentPage}&limit=20`);
                if (sData.success) {
                    const shipmentsData: OrderData[] = sData.shipments.map((s: any) => ({
                        id: s._id,
                        orderId: s.shipmentId || s._id.slice(0, 8).toUpperCase(),
                        userId: s.senderId,
                        merchantId: '',
                        courierId: s.courierId,
                        userName: s.senderName || 'غير معروف',
                        userPhone: s.senderPhone || '',
                        merchantName: '—',
                        merchantPhone: '',
                        merchantAddress: '',
                        courierName: s.courierName || '',
                        courierPhone: s.courierPhone || '',
                        courierVehicle: s.courierVehicle || '',
                        items: [],
                        totalPrice: s.proposedPrice || 0,
                        negotiatedPrice: s.agreedPrice,
                        deliveryPrice: 0,
                        status: s.status || 'pending',
                        courierRating: null,
                        isPrepared: false,
                        createdAt: new Date(s.createdAt),
                        deliveredAt: s.deliveredAt ? new Date(s.deliveredAt) : undefined,
                        type: 'shipment' as const,
                        shipmentDescription: s.description,
                        shipmentSize: s.size,
                        shipmentImage: s.image,
                        pickupAddress: s.pickupAddress,
                        pickupCity: s.pickupCity,
                        deliveryAddress: s.deliveryAddress,
                        deliveryCity: s.deliveryCity,
                        pickupLatitude: s.pickupLatitude,
                        pickupLongitude: s.pickupLongitude,
                        deliveryLatitude: s.deliveryLatitude,
                        deliveryLongitude: s.deliveryLongitude,
                        proposedPrice: s.proposedPrice,
                        agreedPrice: s.agreedPrice,
                    }));
                    allItems = [...allItems, ...shipmentsData];
                    if (typeFilter === 'shipment') setHasMore(sData.hasMore);
                }
            }

            // Sort by date
            allItems.sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime());

            if (reset) {
                setOrders(allItems);
                setPage(2);
            } else {
                setOrders(prev => [...prev, ...allItems]);
                setPage(prev => prev + 1);
            }
        } catch (err) {
            console.error('Error loading orders:', err);
        }
        setLoading(false);
    };

    useEffect(() => {
        loadOrders(true);
    }, [statusFilter, typeFilter]);

    const filteredOrders = orders.filter(order => {
        if (!searchQuery) return true;
        const q = searchQuery.toLowerCase();
        return (
            order.orderId.toLowerCase().includes(q) ||
            order.userName?.toLowerCase().includes(q) ||
            order.merchantName?.toLowerCase().includes(q) ||
            order.courierName?.toLowerCase().includes(q)
        );
    });

    const updateOrderStatus = async (orderId: string, newStatus: string) => {
        try {
            await api.put(`/admin/orders/${orderId}`, { status: newStatus });
            setOrders(prev => prev.map(o => o.id === orderId ? { ...o, status: newStatus } : o));
            if (selectedOrder?.id === orderId) {
                setSelectedOrder({ ...selectedOrder, status: newStatus });
            }
        } catch (err) {
            console.error('Error updating order:', err);
        }
    };

    const formatDate = (date: Date) => {
        return new Intl.DateTimeFormat('ar-SD', {
            year: 'numeric', month: 'short', day: 'numeric',
            hour: '2-digit', minute: '2-digit',
        }).format(date);
    };

    const openMapLink = (lat: number, lng: number) => {
        window.open(`https://www.google.com/maps?q=${lat},${lng}`, '_blank');
    };

    const finalPrice = (order: OrderData) => order.negotiatedPrice || order.totalPrice;

    return (
        <div>
            <div className="header">
                <h1 className="page-title">الطلبات والإرساليات</h1>
            </div>

            {/* الفلاتر والبحث */}
            <div className="table-container" style={{ marginBottom: 24 }}>
                <div style={{ display: 'flex', gap: 16, flexWrap: 'wrap', alignItems: 'center' }}>
                    <div style={{ flex: 1, minWidth: 200, position: 'relative' }}>
                        <Search size={18} style={{ position: 'absolute', right: 12, top: '50%', transform: 'translateY(-50%)', color: 'var(--text-secondary)' }} />
                        <input
                            type="text"
                            placeholder="بحث برقم الطلب أو اسم المستخدم أو التاجر أو المندوب..."
                            value={searchQuery}
                            onChange={(e) => setSearchQuery(e.target.value)}
                            style={{
                                width: '100%', padding: '12px 40px 12px 16px',
                                border: '1px solid var(--border)', borderRadius: 8, fontSize: 14,
                            }}
                        />
                    </div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                        <Truck size={18} color="var(--text-secondary)" />
                        <select
                            value={typeFilter}
                            onChange={(e) => setTypeFilter(e.target.value as any)}
                            style={{
                                padding: '12px 16px', border: '1px solid var(--border)',
                                borderRadius: 8, fontSize: 14, background: 'white', cursor: 'pointer',
                            }}
                        >
                            <option value="all">الكل</option>
                            <option value="order">📦 طلبات فقط</option>
                            <option value="shipment">🚚 إرساليات فقط</option>
                        </select>
                    </div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                        <Filter size={18} color="var(--text-secondary)" />
                        <select
                            value={statusFilter}
                            onChange={(e) => setStatusFilter(e.target.value)}
                            style={{
                                padding: '12px 16px', border: '1px solid var(--border)',
                                borderRadius: 8, fontSize: 14, background: 'white', cursor: 'pointer',
                            }}
                        >
                            <option value="all">جميع الحالات</option>
                            {Object.entries(statusNames).map(([key, name]) => (
                                <option key={key} value={key}>{name}</option>
                            ))}
                        </select>
                    </div>
                </div>
            </div>

            {/* جدول الطلبات */}
            <div className="table-container">
                {loading && orders.length === 0 ? (
                    <div className="empty-state">
                        <div className="loading-spinner" />
                        <p style={{ marginTop: 16 }}>جاري تحميل الطلبات...</p>
                    </div>
                ) : filteredOrders.length === 0 ? (
                    <div className="empty-state">
                        <Package size={64} color="var(--text-secondary)" />
                        <p style={{ marginTop: 16 }}>لا توجد طلبات</p>
                    </div>
                ) : (
                    <>
                        <table className="data-table">
                            <thead>
                                <tr>
                                    <th>النوع</th>
                                    <th>الرقم</th>
                                    <th>المرسل</th>
                                    <th>التاجر</th>
                                    <th>المندوب</th>
                                    <th>المبلغ</th>
                                    <th>الحالة</th>
                                    <th>التاريخ</th>
                                    <th>إجراءات</th>
                                </tr>
                            </thead>
                            <tbody>
                                {filteredOrders.map(order => (
                                    <tr key={order.id} style={{ cursor: 'pointer' }} onClick={() => setSelectedOrder(order)}>
                                        <td>
                                            <span style={{
                                                display: 'inline-flex', alignItems: 'center', gap: 4,
                                                padding: '3px 8px', borderRadius: 6, fontSize: 12, fontWeight: 600,
                                                background: order.type === 'shipment' ? '#f0f9ff' : '#fef3c7',
                                                color: order.type === 'shipment' ? '#0369a1' : '#92400e',
                                            }}>
                                                {order.type === 'shipment' ? '🚚 إرسالية' : '📦 طلب'}
                                            </span>
                                        </td>
                                        <td style={{ fontWeight: 'bold', fontFamily: 'monospace', fontSize: 12 }}>{order.orderId}</td>
                                        <td>{order.userName}</td>
                                        <td>{order.type === 'shipment' ? <span style={{ color: 'var(--text-secondary)', fontSize: 12 }}>—</span> : order.merchantName}</td>
                                        <td>
                                            {order.courierName ? (
                                                <span style={{ display: 'flex', alignItems: 'center', gap: 4 }}>
                                                    <Bike size={14} /> {order.courierName}
                                                </span>
                                            ) : (
                                                <span style={{ color: 'var(--text-secondary)', fontSize: 12 }}>—</span>
                                            )}
                                        </td>
                                        <td style={{ fontWeight: 'bold' }}>
                                            {finalPrice(order).toLocaleString()} ج.س
                                        </td>
                                        <td>
                                            <span
                                                className="badge"
                                                style={{
                                                    background: (statusColors[order.status] || '#999') + '20',
                                                    color: statusColors[order.status] || '#999',
                                                }}
                                            >
                                                {statusNames[order.status] || order.status}
                                            </span>
                                        </td>
                                        <td style={{ color: 'var(--text-secondary)', fontSize: 13 }}>
                                            {order.createdAt.toLocaleDateString('ar-SA')}
                                        </td>
                                        <td>
                                            <button
                                                onClick={(e) => { e.stopPropagation(); setSelectedOrder(order); }}
                                                className="btn btn-secondary"
                                                style={{ padding: '6px 12px', fontSize: 13 }}
                                            >
                                                <Eye size={16} /> تفاصيل
                                            </button>
                                        </td>
                                    </tr>
                                ))}
                            </tbody>
                        </table>

                        {hasMore && (
                            <div style={{ textAlign: 'center', marginTop: 20 }}>
                                <button onClick={() => loadOrders()} disabled={loading} className="btn btn-secondary">
                                    {loading ? 'جاري التحميل...' : 'تحميل المزيد'}
                                </button>
                            </div>
                        )}
                    </>
                )}
            </div>

            {/* نافذة تفاصيل الطلب المحسنة */}
            {selectedOrder && (
                <div
                    className="modal-overlay"
                    style={{ position: 'fixed', top: 0, left: 0, right: 0, bottom: 0, background: 'rgba(0,0,0,0.5)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 1000 }}
                    onClick={() => setSelectedOrder(null)}
                >
                    <div
                        style={{ background: 'white', borderRadius: 16, width: '95%', maxWidth: 650, maxHeight: '92vh', overflow: 'auto', padding: 24 }}
                        onClick={e => e.stopPropagation()}
                    >
                        {/* Header */}
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 20 }}>
                            <h2 style={{ margin: 0, display: 'flex', alignItems: 'center', gap: 8 }}>
                                {selectedOrder.type === 'shipment' ? <Truck size={24} /> : <Package size={24} />}
                                {selectedOrder.type === 'shipment' ? 'إرسالية' : 'طلب'} #{selectedOrder.orderId}
                            </h2>
                            <button onClick={() => setSelectedOrder(null)} style={{ background: 'none', border: 'none', cursor: 'pointer', padding: 8 }}>
                                <X size={24} />
                            </button>
                        </div>

                        {/* حالة الطلب */}
                        <div style={{
                            display: 'flex', alignItems: 'center', gap: 12, padding: 14,
                            background: statusColors[selectedOrder.status] + '10',
                            borderRadius: 12, marginBottom: 16,
                        }}>
                            <span style={{ width: 12, height: 12, borderRadius: '50%', background: statusColors[selectedOrder.status] }} />
                            <span style={{ fontWeight: 'bold', color: statusColors[selectedOrder.status], fontSize: 15 }}>
                                {statusNames[selectedOrder.status]}
                            </span>
                            <select
                                value={selectedOrder.status}
                                onChange={(e) => updateOrderStatus(selectedOrder.id, e.target.value)}
                                style={{ marginRight: 'auto', padding: '6px 10px', borderRadius: 8, border: '1px solid var(--border)', fontSize: 13 }}
                            >
                                {Object.entries(statusNames).map(([key, name]) => (
                                    <option key={key} value={key}>{name}</option>
                                ))}
                            </select>
                        </div>

                        {/* معلومات المشتري */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                <User size={16} /> {selectedOrder.type === 'shipment' ? 'المرسل' : 'المشتري'}
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>الاسم</span>
                                <strong>{selectedOrder.userName}</strong>
                            </div>
                            {selectedOrder.userPhone && (
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Phone size={13} /> الهاتف</span>
                                    <strong dir="ltr">{selectedOrder.userPhone}</strong>
                                </div>
                            )}
                        </div>

                        {/* معلومات التاجر - فقط للطلبات العادية */}
                        {selectedOrder.type === 'order' && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    <Store size={16} /> التاجر
                                </div>
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>المتجر</span>
                                    <strong>{selectedOrder.merchantName}</strong>
                                </div>
                                {selectedOrder.merchantPhone && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Phone size={13} /> الهاتف</span>
                                        <strong dir="ltr">{selectedOrder.merchantPhone}</strong>
                                    </div>
                                )}
                                {selectedOrder.merchantAddress && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><MapPin size={13} /> العنوان</span>
                                        <strong>{selectedOrder.merchantAddress}</strong>
                                    </div>
                                )}
                                {selectedOrder.deliveryInfo?.merchantLatitude && selectedOrder.deliveryInfo?.merchantLongitude && (
                                    <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Navigation size={13} /> الموقع على الخريطة</span>
                                        <button
                                            onClick={() => openMapLink(selectedOrder.deliveryInfo!.merchantLatitude!, selectedOrder.deliveryInfo!.merchantLongitude!)}
                                            style={{
                                                background: '#e8f5e9', color: '#2e7d32', border: '1px solid #a5d6a7',
                                                borderRadius: 8, padding: '5px 12px', cursor: 'pointer', fontSize: 13,
                                                fontWeight: 600, display: 'flex', alignItems: 'center', gap: 4,
                                            }}
                                        >
                                            <ExternalLink size={13} /> فتح الخريطة
                                        </button>
                                    </div>
                                )}
                            </div>
                        )}

                        {/* تفاصيل الإرسالية - فقط للإرساليات */}
                        {selectedOrder.type === 'shipment' && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    <Truck size={16} /> تفاصيل الإرسالية
                                </div>
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>الوصف</span>
                                    <strong>{selectedOrder.shipmentDescription || '—'}</strong>
                                </div>
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>الحجم</span>
                                    <strong>{selectedOrder.shipmentSize === 'small' ? '📦 صغير' : selectedOrder.shipmentSize === 'medium' ? '📦 متوسط' : '📦 كبير'}</strong>
                                </div>
                                {selectedOrder.pickupAddress && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666' }}>موقع الاستلام</span>
                                        <strong>{selectedOrder.pickupCity ? `${selectedOrder.pickupCity} - ` : ''}{selectedOrder.pickupAddress}</strong>
                                    </div>
                                )}
                                {selectedOrder.deliveryAddress && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666' }}>موقع التوصيل</span>
                                        <strong>{selectedOrder.deliveryCity ? `${selectedOrder.deliveryCity} - ` : ''}{selectedOrder.deliveryAddress}</strong>
                                    </div>
                                )}
                                {selectedOrder.pickupLatitude && selectedOrder.pickupLongitude && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Navigation size={13} /> خريطة الاستلام</span>
                                        <button onClick={() => openMapLink(selectedOrder.pickupLatitude!, selectedOrder.pickupLongitude!)} style={{ background: '#e8f5e9', color: '#2e7d32', border: '1px solid #a5d6a7', borderRadius: 8, padding: '5px 12px', cursor: 'pointer', fontSize: 13, fontWeight: 600, display: 'flex', alignItems: 'center', gap: 4 }}>
                                            <ExternalLink size={13} /> فتح
                                        </button>
                                    </div>
                                )}
                                {selectedOrder.deliveryLatitude && selectedOrder.deliveryLongitude && (
                                    <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Navigation size={13} /> خريطة التوصيل</span>
                                        <button onClick={() => openMapLink(selectedOrder.deliveryLatitude!, selectedOrder.deliveryLongitude!)} style={{ background: '#e3f2fd', color: '#1565c0', border: '1px solid #90caf9', borderRadius: 8, padding: '5px 12px', cursor: 'pointer', fontSize: 13, fontWeight: 600, display: 'flex', alignItems: 'center', gap: 4 }}>
                                            <ExternalLink size={13} /> فتح
                                        </button>
                                    </div>
                                )}
                                {selectedOrder.shipmentImage && (
                                    <div style={{ marginTop: 8 }}>
                                        <img src={selectedOrder.shipmentImage} alt="صورة الإرسالية" style={{ width: '100%', maxHeight: 200, objectFit: 'cover', borderRadius: 10 }} />
                                    </div>
                                )}
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>السعر المقترح</span>
                                    <strong>{selectedOrder.proposedPrice?.toLocaleString() || '—'} ج.س</strong>
                                </div>
                                {selectedOrder.agreedPrice != null && (
                                    <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                        <span style={{ color: '#666' }}>السعر المتفق عليه</span>
                                        <strong style={{ color: '#f59e0b' }}>{selectedOrder.agreedPrice.toLocaleString()} ج.س</strong>
                                    </div>
                                )}
                            </div>
                        )}

                        {/* معلومات المندوب */}
                        {selectedOrder.courierId && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    <Bike size={16} /> المندوب
                                </div>
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>الاسم</span>
                                    <strong>{selectedOrder.courierName || 'غير معروف'}</strong>
                                </div>
                                {selectedOrder.courierPhone && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Phone size={13} /> الهاتف</span>
                                        <strong dir="ltr">{selectedOrder.courierPhone}</strong>
                                    </div>
                                )}
                                {selectedOrder.courierVehicle && (
                                    <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                        <span style={{ color: '#666' }}>المركبة</span>
                                        <strong>{vehicleNames[selectedOrder.courierVehicle] || selectedOrder.courierVehicle}</strong>
                                    </div>
                                )}
                            </div>
                        )}

                        {/* موقع التوصيل */}
                        {selectedOrder.deliveryInfo && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    <MapPin size={16} /> موقع التوصيل
                                </div>
                                {selectedOrder.deliveryInfo.city && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666' }}>المدينة</span>
                                        <strong>{selectedOrder.deliveryInfo.city}</strong>
                                    </div>
                                )}
                                {selectedOrder.deliveryInfo.address && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666' }}>العنوان</span>
                                        <strong>{selectedOrder.deliveryInfo.address}</strong>
                                    </div>
                                )}
                                {selectedOrder.deliveryInfo.description && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666' }}>وصف الموقع</span>
                                        <strong>{selectedOrder.deliveryInfo.description}</strong>
                                    </div>
                                )}
                                {selectedOrder.deliveryInfo.phone && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Phone size={13} /> هاتف التوصيل</span>
                                        <strong dir="ltr">{selectedOrder.deliveryInfo.phone}</strong>
                                    </div>
                                )}
                                {selectedOrder.deliveryInfo.distance != null && (
                                    <div style={infoRowStyle}>
                                        <span style={{ color: '#666' }}>المسافة</span>
                                        <strong>{selectedOrder.deliveryInfo.distance.toFixed(1)} كم</strong>
                                    </div>
                                )}
                                {selectedOrder.deliveryInfo.latitude && selectedOrder.deliveryInfo.longitude && (
                                    <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                        <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 4 }}><Navigation size={13} /> الموقع على الخريطة</span>
                                        <button
                                            onClick={() => openMapLink(selectedOrder.deliveryInfo!.latitude!, selectedOrder.deliveryInfo!.longitude!)}
                                            style={{
                                                background: '#e3f2fd', color: '#1565c0', border: '1px solid #90caf9',
                                                borderRadius: 8, padding: '5px 12px', cursor: 'pointer', fontSize: 13,
                                                fontWeight: 600, display: 'flex', alignItems: 'center', gap: 4,
                                            }}
                                        >
                                            <ExternalLink size={13} /> فتح الخريطة
                                        </button>
                                    </div>
                                )}
                            </div>
                        )}

                        {/* تفاصيل الأسعار */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                <DollarSign size={16} /> تفاصيل الأسعار
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>سعر المنتجات</span>
                                <strong>{selectedOrder.totalPrice.toLocaleString()} ج.س</strong>
                            </div>
                            {selectedOrder.negotiatedPrice != null && selectedOrder.negotiatedPrice !== selectedOrder.totalPrice && (
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>السعر بعد التفاوض</span>
                                    <strong style={{ color: '#22c55e' }}>{selectedOrder.negotiatedPrice.toLocaleString()} ج.س</strong>
                                </div>
                            )}
                            {selectedOrder.deliveryPrice != null && (
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>سعر التوصيل</span>
                                    <strong style={{ color: '#6366f1' }}>{selectedOrder.deliveryPrice.toLocaleString()} ج.س</strong>
                                </div>
                            )}
                            {selectedOrder.deliveryInfo?.proposedPrice != null && (
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>السعر المقترح (نظام)</span>
                                    <strong>{selectedOrder.deliveryInfo.proposedPrice.toLocaleString()} ج.س</strong>
                                </div>
                            )}
                            {selectedOrder.deliveryInfo?.agreedPrice != null && (
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>السعر المتفق عليه</span>
                                    <strong style={{ color: '#f59e0b' }}>{selectedOrder.deliveryInfo.agreedPrice.toLocaleString()} ج.س</strong>
                                </div>
                            )}
                            <div style={{ ...infoRowStyle, borderBottom: 'none', paddingTop: 10 }}>
                                <span style={{ fontWeight: 700, fontSize: 15 }}>الإجمالي النهائي</span>
                                <strong style={{ fontSize: 18, color: 'var(--primary)' }}>
                                    {((selectedOrder.negotiatedPrice || selectedOrder.totalPrice) + (selectedOrder.deliveryPrice || 0)).toLocaleString()} ج.س
                                </strong>
                            </div>
                        </div>

                        {/* التواريخ */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                <Clock size={16} /> التواريخ
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>تاريخ الإنشاء</span>
                                <strong>{formatDate(selectedOrder.createdAt)}</strong>
                            </div>
                            {selectedOrder.paidAt && (
                                <div style={infoRowStyle}>
                                    <span style={{ color: '#666' }}>تاريخ الدفع</span>
                                    <strong>{formatDate(selectedOrder.paidAt)}</strong>
                                </div>
                            )}
                            {selectedOrder.deliveredAt && (
                                <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                    <span style={{ color: '#666' }}>تاريخ التسليم</span>
                                    <strong style={{ color: '#22c55e' }}>{formatDate(selectedOrder.deliveredAt)}</strong>
                                </div>
                            )}
                        </div>

                        {/* تقييم المندوب */}
                        {selectedOrder.courierRating && (
                            <div style={{ ...sectionStyle, background: '#fef3c7', border: '1px solid #fde68a' }}>
                                <div style={{ ...sectionTitleStyle, color: '#92400e', borderBottom: '2px solid #fde68a' }}>
                                    <Star size={16} fill="#f59e0b" color="#f59e0b" /> تقييم المندوب
                                </div>
                                <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                                    {[1, 2, 3, 4, 5].map(s => (
                                        <Star key={s} size={20} fill={s <= (selectedOrder.courierRating || 0) ? '#f59e0b' : 'transparent'} color={s <= (selectedOrder.courierRating || 0) ? '#f59e0b' : '#d1d5db'} />
                                    ))}
                                    <span style={{ fontWeight: 'bold', color: '#92400e', marginRight: 8, fontSize: 16 }}>
                                        {selectedOrder.courierRating}/5
                                    </span>
                                </div>
                            </div>
                        )}

                        {/* معلومات إضافية */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                <Hash size={16} /> معلومات إضافية
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>معرف الطلب</span>
                                <strong style={{ fontFamily: 'monospace', fontSize: 12, color: '#999' }}>{selectedOrder.id}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>التحضير</span>
                                <strong style={{ color: selectedOrder.isPrepared ? '#22c55e' : '#999' }}>
                                    {selectedOrder.isPrepared ? '✅ تم التحضير' : '⏳ لم يحضر'}
                                </strong>
                            </div>
                            {selectedOrder.deliveryInfo?.isPublished != null && (
                                <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                    <span style={{ color: '#666' }}>نشر للتوصيل</span>
                                    <strong style={{ color: selectedOrder.deliveryInfo.isPublished ? '#22c55e' : '#999' }}>
                                        {selectedOrder.deliveryInfo.isPublished ? '✅ تم النشر' : '❌ لم ينشر'}
                                    </strong>
                                </div>
                            )}
                        </div>

                        {/* المنتجات */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                <CreditCard size={16} /> المنتجات ({selectedOrder.items.length})
                            </div>
                            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                                {selectedOrder.items.map((item, index) => (
                                    <div
                                        key={index}
                                        style={{
                                            display: 'flex', alignItems: 'center', gap: 12,
                                            padding: 10, background: 'white', borderRadius: 10,
                                            border: '1px solid #eee',
                                        }}
                                    >
                                        {item.productImage && (
                                            <img src={item.productImage} alt="" style={{ width: 44, height: 44, borderRadius: 8, objectFit: 'cover' }} />
                                        )}
                                        <div style={{ flex: 1 }}>
                                            <div style={{ fontWeight: 600, fontSize: 14 }}>{item.productName}</div>
                                            <div style={{ fontSize: 12, color: '#888' }}>
                                                الكمية: {item.quantity} × {item.price.toLocaleString()} ج.س
                                            </div>
                                            {item.note && (
                                                <div style={{ fontSize: 11, color: '#aaa', marginTop: 2 }}>📝 {item.note}</div>
                                            )}
                                        </div>
                                        <div style={{ fontWeight: 'bold', fontSize: 14 }}>
                                            {(item.price * item.quantity).toLocaleString()} ج.س
                                        </div>
                                    </div>
                                ))}
                            </div>
                        </div>
                    </div>
                </div>
            )}
        </div>
    );
}
