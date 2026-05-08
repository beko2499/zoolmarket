import { useState, useEffect } from 'react';
import { api } from '../lib/api';
import type { User } from '../types';
import { Bike, CheckCircle, XCircle, Eye, ShieldOff, ShieldCheck } from 'lucide-react';

export default function Couriers() {
    const [couriers, setCouriers] = useState<User[]>([]);
    const [loading, setLoading] = useState(true);
    const [activeTab, setActiveTab] = useState<'pending' | 'approved' | 'rejected' | 'banned'>('pending');
    const [selectedCourier, setSelectedCourier] = useState<User | null>(null);
    const [rejectReason, setRejectReason] = useState('');
    const [zoomedImage, setZoomedImage] = useState<string | null>(null);

    useEffect(() => {
        loadCouriers();
    }, [activeTab]);

    const loadCouriers = async () => {
        setLoading(true);
        try {
            const data = await api.get(`/admin/users?role=courier&status=${activeTab}`);
            if (data.success) {
                const users = data.users.map((u: any) => ({
                    ...u,
                    uid: u._id,
                    createdAt: new Date(u.createdAt),
                }));
                setCouriers(users);
            }
        } catch (error) {
            console.error('Error loading couriers:', error);
        } finally {
            setLoading(false);
        }
    };

    const approveCourier = async (courier: User) => {
        if (!confirm('هل تريد الموافقة على هذا المندوب؟')) return;

        try {
            await api.put(`/admin/users/${courier.uid}`, { accountStatus: 'approved' });
            alert('تم الموافقة على المندوب بنجاح');
            loadCouriers();
        } catch (error) {
            console.error('Error approving courier:', error);
            alert('حدث خطأ');
        }
    };

    const rejectCourier = async (courier: User) => {
        if (!rejectReason.trim()) {
            alert('الرجاء إدخال سبب الرفض');
            return;
        }

        try {
            await api.put(`/admin/users/${courier.uid}`, {
                accountStatus: 'rejected',
                rejectionReason: rejectReason,
            });

            alert('تم رفض المندوب');
            setSelectedCourier(null);
            setRejectReason('');
            loadCouriers();
        } catch (error) {
            console.error('Error rejecting courier:', error);
            alert('حدث خطأ');
        }
    };

    const banCourier = async (courier: User) => {
        if (!confirm(`هل تريد حظر "${courier.name}"؟\nلن يتمكن من تفعيل حالة النشاط أو استقبال طلبات.`)) return;

        try {
            await api.put(`/admin/users/${courier.uid}`, { accountStatus: 'banned' });
            alert('تم حظر المندوب');
            setSelectedCourier(null);
            loadCouriers();
        } catch (error) {
            console.error('Error banning courier:', error);
            alert('حدث خطأ');
        }
    };

    const unbanCourier = async (courier: User) => {
        if (!confirm(`هل تريد إلغاء حظر "${courier.name}"؟`)) return;

        try {
            await api.put(`/admin/users/${courier.uid}`, { accountStatus: 'approved' });
            alert('تم إلغاء الحظر');
            setSelectedCourier(null);
            loadCouriers();
        } catch (error) {
            console.error('Error unbanning courier:', error);
            alert('حدث خطأ');
        }
    };

    const vehicleTypeLabels: Record<string, string> = {
        motorcycle: 'دراجة نارية',
        car: 'سيارة',
        tuk_tuk: 'ركشة / توك توك',
        bicycle: 'دراجة هوائية',
    };

    const getStatusBadge = (status: string) => {
        const labels: Record<string, string> = {
            pending: 'قيد المراجعة',
            approved: 'موثق',
            rejected: 'مرفوض',
            banned: '🚫 محظور',
        };
        return <span className={`badge badge-${status}`}>{labels[status] || status}</span>;
    };

    const renderImageCard = (src: string | undefined, label: string) => {
        if (!src) return null;
        return (
            <div style={{ textAlign: 'center' }}>
                <div style={{ fontSize: 12, color: '#888', marginBottom: 6 }}>{label}</div>
                <img
                    src={src}
                    alt={label}
                    onClick={() => setZoomedImage(src)}
                    style={{
                        width: '100%',
                        maxWidth: 220,
                        height: 150,
                        objectFit: 'cover',
                        borderRadius: 10,
                        border: '2px solid #e0e0e0',
                        cursor: 'pointer',
                        transition: 'transform 0.2s, box-shadow 0.2s',
                    }}
                    onMouseOver={e => { (e.target as HTMLImageElement).style.transform = 'scale(1.03)'; (e.target as HTMLImageElement).style.boxShadow = '0 4px 16px rgba(0,0,0,0.15)'; }}
                    onMouseOut={e => { (e.target as HTMLImageElement).style.transform = 'scale(1)'; (e.target as HTMLImageElement).style.boxShadow = 'none'; }}
                />
            </div>
        );
    };

    const sectionStyle = {
        background: '#f9fafb',
        borderRadius: 12,
        padding: '16px 20px',
        marginBottom: 16,
        border: '1px solid #eef0f2',
    };

    const sectionTitleStyle = {
        fontSize: 16,
        fontWeight: 700 as const,
        color: '#1a1a2e',
        marginBottom: 14,
        display: 'flex',
        alignItems: 'center',
        gap: 8,
        borderBottom: '2px solid #e8e8e8',
        paddingBottom: 10,
    };

    const infoRowStyle = {
        display: 'flex',
        justifyContent: 'space-between',
        padding: '8px 0',
        borderBottom: '1px solid #f0f0f0',
        fontSize: 14,
    };

    return (
        <div>
            <div className="header">
                <h1 className="page-title">
                    <Bike size={28} style={{ marginLeft: 12 }} />
                    المندوبين
                </h1>
            </div>

            {/* Tabs */}
            <div className="tabs">
                <button
                    className={`tab ${activeTab === 'pending' ? 'active' : ''}`}
                    onClick={() => setActiveTab('pending')}
                >
                    قيد المراجعة
                </button>
                <button
                    className={`tab ${activeTab === 'approved' ? 'active' : ''}`}
                    onClick={() => setActiveTab('approved')}
                >
                    موثق
                </button>
                <button
                    className={`tab ${activeTab === 'rejected' ? 'active' : ''}`}
                    onClick={() => setActiveTab('rejected')}
                >
                    مرفوض
                </button>
                <button
                    className={`tab ${activeTab === 'banned' ? 'active' : ''}`}
                    onClick={() => setActiveTab('banned')}
                    style={activeTab === 'banned' ? { background: '#374151' } : {}}
                >
                    محظور
                </button>
            </div>

            {/* Table */}
            <div className="table-container">
                <table>
                    <thead>
                        <tr>
                            <th>الاسم</th>
                            <th>الهاتف</th>
                            <th>المدينة</th>
                            <th>نوع المركبة</th>
                            <th>الحالة</th>
                            <th>الإجراءات</th>
                        </tr>
                    </thead>
                    <tbody>
                        {loading ? (
                            <tr>
                                <td colSpan={6}>
                                    <div className="loading">
                                        <div className="spinner"></div>
                                    </div>
                                </td>
                            </tr>
                        ) : couriers.length === 0 ? (
                            <tr>
                                <td colSpan={6}>
                                    <div className="empty-state">لا يوجد مندوبين</div>
                                </td>
                            </tr>
                        ) : (
                            couriers.map(courier => (
                                <tr key={courier.uid}>
                                    <td>{courier.name || '-'}</td>
                                    <td>{courier.phone || '-'}</td>
                                    <td>{courier.courierInfo?.workCity || courier.city || '-'}</td>
                                    <td>{vehicleTypeLabels[courier.courierInfo?.vehicleType || ''] || courier.courierInfo?.vehicleType || '-'}</td>
                                    <td>{getStatusBadge(courier.accountStatus)}</td>
                                    <td>
                                        <div style={{ display: 'flex', gap: 8 }}>
                                            <button
                                                className="btn btn-primary"
                                                onClick={() => setSelectedCourier(courier)}
                                                title="عرض التفاصيل"
                                            >
                                                <Eye size={16} />
                                            </button>
                                            {courier.accountStatus === 'pending' && (
                                                <>
                                                    <button
                                                        className="btn btn-success"
                                                        onClick={() => approveCourier(courier)}
                                                        title="موافقة"
                                                    >
                                                        <CheckCircle size={16} />
                                                    </button>
                                                    <button
                                                        className="btn btn-danger"
                                                        onClick={() => setSelectedCourier(courier)}
                                                        title="رفض"
                                                    >
                                                        <XCircle size={16} />
                                                    </button>
                                                </>
                                            )}
                                            {courier.accountStatus === 'approved' && (
                                                <button
                                                    className="btn btn-warning"
                                                    onClick={() => banCourier(courier)}
                                                    title="حظر"
                                                >
                                                    <ShieldOff size={16} />
                                                </button>
                                            )}
                                            {courier.accountStatus === 'banned' && (
                                                <button
                                                    className="btn btn-success"
                                                    onClick={() => unbanCourier(courier)}
                                                    title="إلغاء الحظر"
                                                >
                                                    <ShieldCheck size={16} />
                                                </button>
                                            )}
                                        </div>
                                    </td>
                                </tr>
                            ))
                        )}
                    </tbody>
                </table>
            </div>

            {/* Zoomed Image Overlay */}
            {zoomedImage && (
                <div
                    onClick={() => setZoomedImage(null)}
                    style={{
                        position: 'fixed', inset: 0, zIndex: 10000,
                        background: 'rgba(0,0,0,0.85)',
                        display: 'flex', alignItems: 'center', justifyContent: 'center',
                        cursor: 'zoom-out',
                    }}
                >
                    <img
                        src={zoomedImage}
                        alt="zoom"
                        style={{ maxWidth: '90vw', maxHeight: '90vh', borderRadius: 12, boxShadow: '0 8px 32px rgba(0,0,0,0.5)' }}
                    />
                </div>
            )}

            {/* Details Modal */}
            {selectedCourier && (
                <div className="modal-overlay" onClick={() => setSelectedCourier(null)}>
                    <div
                        className="modal"
                        onClick={e => e.stopPropagation()}
                        style={{ maxWidth: 700, maxHeight: '90vh', overflowY: 'auto' }}
                    >
                        <h2 className="modal-title" style={{ fontSize: 20, marginBottom: 20 }}>
                            📋 تفاصيل المندوب
                            {selectedCourier.accountStatus === 'banned' && (
                                <span className="badge badge-banned" style={{ marginRight: 12, fontSize: 14 }}>🚫 محظور</span>
                            )}
                        </h2>

                        {/* 1. Personal Info */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                👤 المعلومات الشخصية
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>الاسم</span>
                                <strong>{selectedCourier.name || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>الهاتف</span>
                                <strong dir="ltr">{selectedCourier.phone || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>البريد</span>
                                <strong>{selectedCourier.email || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>مدينة العمل</span>
                                <strong>{selectedCourier.courierInfo?.workCity || 'غير محدد'}</strong>
                            </div>
                            <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                <span style={{ color: '#666' }}>العنوان</span>
                                <strong>{selectedCourier.courierInfo?.address || 'غير محدد'}</strong>
                            </div>
                        </div>

                        {/* 2. Selfie */}
                        {selectedCourier.courierInfo?.selfieImage && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    📸 صورة سيلفي
                                </div>
                                <div style={{ textAlign: 'center' }}>
                                    {renderImageCard(selectedCourier.courierInfo.selfieImage, 'صورة السيلفي')}
                                </div>
                            </div>
                        )}

                        {/* 3. ID Card */}
                        {(selectedCourier.courierInfo?.idCardImage || selectedCourier.courierInfo?.idCardBackImage) && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    🪪 بطاقة الهوية
                                </div>
                                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
                                    {renderImageCard(selectedCourier.courierInfo?.idCardImage, 'الوجه الأمامي')}
                                    {renderImageCard(selectedCourier.courierInfo?.idCardBackImage, 'الوجه الخلفي')}
                                </div>
                            </div>
                        )}

                        {/* 4. License */}
                        {(selectedCourier.courierInfo?.licenseImage || selectedCourier.courierInfo?.licenseBackImage) && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    🪪 رخصة القيادة
                                </div>
                                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
                                    {renderImageCard(selectedCourier.courierInfo?.licenseImage, 'الوجه الأمامي')}
                                    {renderImageCard(selectedCourier.courierInfo?.licenseBackImage, 'الوجه الخلفي')}
                                </div>
                            </div>
                        )}

                        {/* 5. Vehicle Registration */}
                        {selectedCourier.courierInfo?.vehicleRegImage && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    📄 ترخيص المركبة
                                </div>
                                <div style={{ textAlign: 'center' }}>
                                    {renderImageCard(selectedCourier.courierInfo.vehicleRegImage, 'صورة الترخيص')}
                                </div>
                            </div>
                        )}

                        {/* 6. Vehicle Info */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                🚗 معلومات المركبة
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>نوع المركبة</span>
                                <strong>{vehicleTypeLabels[selectedCourier.courierInfo?.vehicleType || ''] || selectedCourier.courierInfo?.vehicleType || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>موديل المركبة</span>
                                <strong>{selectedCourier.courierInfo?.vehicleModel || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>لون المركبة</span>
                                <strong>{selectedCourier.courierInfo?.vehicleColor || 'غير محدد'}</strong>
                            </div>
                            <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                <span style={{ color: '#666' }}>رقم اللوحة</span>
                                <strong>{selectedCourier.courierInfo?.vehiclePlate || 'غير محدد'}</strong>
                            </div>
                        </div>

                        {/* Vehicle Photos */}
                        {(selectedCourier.courierInfo?.vehicleImage || selectedCourier.courierInfo?.vehicleImage2 || selectedCourier.courierInfo?.vehicleImage3 || selectedCourier.courierInfo?.vehicleImage4) && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    📷 صور المركبة
                                </div>
                                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
                                    {renderImageCard(selectedCourier.courierInfo?.vehicleImage, 'صورة 1')}
                                    {renderImageCard(selectedCourier.courierInfo?.vehicleImage2, 'صورة 2')}
                                    {renderImageCard(selectedCourier.courierInfo?.vehicleImage3, 'صورة 3')}
                                    {renderImageCard(selectedCourier.courierInfo?.vehicleImage4, 'صورة 4')}
                                </div>
                            </div>
                        )}

                        {selectedCourier.accountStatus === 'pending' && (
                            <div className="form-group">
                                <label className="form-label">سبب الرفض (اختياري للموافقة):</label>
                                <textarea
                                    className="form-textarea"
                                    value={rejectReason}
                                    onChange={e => setRejectReason(e.target.value)}
                                    placeholder="أدخل سبب الرفض..."
                                />
                            </div>
                        )}

                        <div className="modal-actions">
                            <button className="btn" onClick={() => setSelectedCourier(null)}>
                                إغلاق
                            </button>
                            {selectedCourier.accountStatus === 'pending' && (
                                <>
                                    <button
                                        className="btn btn-success"
                                        onClick={() => approveCourier(selectedCourier)}
                                    >
                                        <CheckCircle size={16} /> موافقة
                                    </button>
                                    <button
                                        className="btn btn-danger"
                                        onClick={() => rejectCourier(selectedCourier)}
                                    >
                                        <XCircle size={16} /> رفض
                                    </button>
                                </>
                            )}
                            {selectedCourier.accountStatus === 'approved' && (
                                <button
                                    className="btn btn-warning"
                                    onClick={() => banCourier(selectedCourier)}
                                >
                                    <ShieldOff size={16} /> حظر المندوب
                                </button>
                            )}
                            {selectedCourier.accountStatus === 'banned' && (
                                <button
                                    className="btn btn-success"
                                    onClick={() => unbanCourier(selectedCourier)}
                                >
                                    <ShieldCheck size={16} /> إلغاء الحظر
                                </button>
                            )}
                        </div>
                    </div>
                </div>
            )}
        </div>
    );
}
