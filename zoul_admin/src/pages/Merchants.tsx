import { useState, useEffect } from 'react';
import { api } from '../lib/api';
import type { User } from '../types';
import { Store, CheckCircle, XCircle, Eye, ExternalLink, ShieldOff, ShieldCheck } from 'lucide-react';

export default function Merchants() {
    const [merchants, setMerchants] = useState<User[]>([]);
    const [loading, setLoading] = useState(true);
    const [activeTab, setActiveTab] = useState<'pending' | 'approved' | 'rejected' | 'banned'>('pending');
    const [selectedMerchant, setSelectedMerchant] = useState<User | null>(null);
    const [rejectReason, setRejectReason] = useState('');

    useEffect(() => {
        loadMerchants();
    }, [activeTab]);

    const loadMerchants = async () => {
        setLoading(true);
        try {
            const data = await api.get(`/admin/users?role=merchant&status=${activeTab}`);
            if (data.success) {
                const users = data.users.map((u: any) => ({
                    ...u,
                    uid: u._id,
                    createdAt: new Date(u.createdAt),
                }));
                setMerchants(users);
            }
        } catch (error) {
            console.error('Error loading merchants:', error);
        } finally {
            setLoading(false);
        }
    };

    const approveMerchant = async (merchant: User) => {
        if (!confirm('هل تريد الموافقة على هذا التاجر؟')) return;

        try {
            await api.put(`/admin/users/${merchant.uid}`, { accountStatus: 'approved' });
            await api.put(`/admin/users/${merchant.uid}/verify-products`);
            alert('تم الموافقة على التاجر بنجاح');
            loadMerchants();
        } catch (error) {
            console.error('Error approving merchant:', error);
            alert('حدث خطأ');
        }
    };

    const rejectMerchant = async (merchant: User) => {
        if (!rejectReason.trim()) {
            alert('الرجاء إدخال سبب الرفض');
            return;
        }

        try {
            await api.put(`/admin/users/${merchant.uid}`, {
                accountStatus: 'rejected',
                rejectionReason: rejectReason,
            });

            alert('تم رفض التاجر');
            setSelectedMerchant(null);
            setRejectReason('');
            loadMerchants();
        } catch (error) {
            console.error('Error rejecting merchant:', error);
            alert('حدث خطأ');
        }
    };

    const banMerchant = async (merchant: User) => {
        if (!confirm(`هل تريد حظر "${merchant.merchantInfo?.storeName || merchant.name}"؟\nسيتم إخفاء جميع منتجاته من المتجر.`)) return;

        try {
            await api.put(`/admin/users/${merchant.uid}`, { accountStatus: 'banned' });
            alert('تم حظر التاجر وإخفاء منتجاته');
            setSelectedMerchant(null);
            loadMerchants();
        } catch (error) {
            console.error('Error banning merchant:', error);
            alert('حدث خطأ');
        }
    };

    const unbanMerchant = async (merchant: User) => {
        if (!confirm(`هل تريد إلغاء حظر "${merchant.merchantInfo?.storeName || merchant.name}"؟\nسيتم إعادة تفعيل منتجاته.`)) return;

        try {
            await api.put(`/admin/users/${merchant.uid}`, { accountStatus: 'approved' });
            await api.put(`/admin/users/${merchant.uid}/verify-products`);
            alert('تم إلغاء الحظر وإعادة تفعيل المنتجات');
            setSelectedMerchant(null);
            loadMerchants();
        } catch (error) {
            console.error('Error unbanning merchant:', error);
            alert('حدث خطأ');
        }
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

    return (
        <div>
            <div className="header">
                <h1 className="page-title">
                    <Store size={28} style={{ marginLeft: 12 }} />
                    التجار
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
                            <th>اسم المتجر</th>
                            <th>البريد</th>
                            <th>الهاتف</th>
                            <th>نوع النشاط</th>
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
                        ) : merchants.length === 0 ? (
                            <tr>
                                <td colSpan={6}>
                                    <div className="empty-state">لا يوجد تجار</div>
                                </td>
                            </tr>
                        ) : (
                            merchants.map(merchant => (
                                <tr key={merchant.uid}>
                                    <td>{merchant.merchantInfo?.storeName || merchant.name || '-'}</td>
                                    <td>{merchant.email}</td>
                                    <td>{merchant.phone || '-'}</td>
                                    <td>{merchant.merchantInfo?.businessType || '-'}</td>
                                    <td>{getStatusBadge(merchant.accountStatus)}</td>
                                    <td>
                                        <div style={{ display: 'flex', gap: 8 }}>
                                            <button
                                                className="btn btn-primary"
                                                onClick={() => setSelectedMerchant(merchant)}
                                                title="عرض التفاصيل"
                                            >
                                                <Eye size={16} />
                                            </button>
                                            {merchant.accountStatus === 'pending' && (
                                                <>
                                                    <button
                                                        className="btn btn-success"
                                                        onClick={() => approveMerchant(merchant)}
                                                        title="موافقة"
                                                    >
                                                        <CheckCircle size={16} />
                                                    </button>
                                                    <button
                                                        className="btn btn-danger"
                                                        onClick={() => setSelectedMerchant(merchant)}
                                                        title="رفض"
                                                    >
                                                        <XCircle size={16} />
                                                    </button>
                                                </>
                                            )}
                                            {merchant.accountStatus === 'approved' && (
                                                <button
                                                    className="btn btn-warning"
                                                    onClick={() => banMerchant(merchant)}
                                                    title="حظر"
                                                >
                                                    <ShieldOff size={16} />
                                                </button>
                                            )}
                                            {merchant.accountStatus === 'banned' && (
                                                <button
                                                    className="btn btn-success"
                                                    onClick={() => unbanMerchant(merchant)}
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

            {/* Modal */}
            {selectedMerchant && (
                <div className="modal-overlay" onClick={() => setSelectedMerchant(null)}>
                    <div className="modal" onClick={e => e.stopPropagation()}>
                        <h2 className="modal-title">تفاصيل التاجر</h2>

                        {selectedMerchant.merchantInfo?.coverImage && (
                            <div style={{ marginBottom: 16, borderRadius: '8px', overflow: 'hidden', height: '120px' }}>
                                <img
                                    src={selectedMerchant.merchantInfo.coverImage}
                                    alt="غلاف المتجر"
                                    style={{ width: '100%', height: '100%', objectFit: 'cover' }}
                                />
                            </div>
                        )}

                        <div style={{ display: 'flex', alignItems: 'center', marginBottom: 20 }}>
                            {selectedMerchant.profileImage ? (
                                <img
                                    src={selectedMerchant.profileImage}
                                    alt="صورة الملف الشخصي"
                                    style={{ width: '60px', height: '60px', borderRadius: '50%', objectFit: 'cover', marginLeft: '12px', border: '2px solid #ddd' }}
                                />
                            ) : (
                                <div style={{ width: '60px', height: '60px', borderRadius: '50%', backgroundColor: '#f0f0f0', display: 'flex', alignItems: 'center', justifyContent: 'center', marginLeft: '12px', border: '2px solid #ddd' }}>
                                    <span style={{ fontSize: '24px', color: '#888' }}>?</span>
                                </div>
                            )}
                            <div>
                                <h3 style={{ margin: 0, fontSize: '1.2rem' }}>{selectedMerchant.merchantInfo?.storeName || 'بدون اسم متجر'}</h3>
                                <span style={{ color: '#666', fontSize: '0.9rem' }}>{selectedMerchant.merchantInfo?.businessType || 'نشاط غير محدد'}</span>
                                {selectedMerchant.accountStatus === 'banned' && (
                                    <div style={{ marginTop: 4 }}>
                                        <span className="badge badge-banned">🚫 محظور</span>
                                    </div>
                                )}
                            </div>
                        </div>

                        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px', marginBottom: '20px' }}>
                            <div>
                                <strong>اسم المالك:</strong> <br />{selectedMerchant.name || 'غير محدد'}
                            </div>
                            <div>
                                <strong>الهاتف:</strong> <br /><span dir="ltr">{selectedMerchant.phone || 'غير محدد'}</span>
                            </div>
                            <div>
                                <strong>البريد الإلكتروني:</strong> <br />{selectedMerchant.email || 'غير محدد'}
                            </div>
                            <div>
                                <strong>المدينة:</strong> <br />{selectedMerchant.city || 'غير محدد'}
                            </div>
                            <div style={{ gridColumn: '1 / -1' }}>
                                <strong>العنوان التفصيلي:</strong> <br />{selectedMerchant.merchantInfo?.storeAddress || 'غير محدد'}
                            </div>
                            <div style={{ gridColumn: '1 / -1' }}>
                                <strong>وصف المتجر:</strong> <br />{selectedMerchant.merchantInfo?.storeDescription || 'لا يوجد وصف'}
                            </div>
                        </div>

                        <div style={{ display: 'flex', gap: '12px', marginBottom: '20px', flexWrap: 'wrap' }}>
                            {selectedMerchant.merchantInfo?.idCardImage && (
                                <a
                                    href={selectedMerchant.merchantInfo.idCardImage}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="btn btn-primary"
                                    style={{ flex: 1, display: 'flex', justifyContent: 'center', alignItems: 'center', gap: '8px' }}
                                >
                                    <ExternalLink size={16} /> عرض إثبات الهوية
                                </a>
                            )}

                            {selectedMerchant.merchantInfo?.latitude && selectedMerchant.merchantInfo?.longitude && (
                                <a
                                    href={`https://www.google.com/maps/search/?api=1&query=${selectedMerchant.merchantInfo.latitude},${selectedMerchant.merchantInfo.longitude}`}
                                    target="_blank"
                                    rel="noopener noreferrer"
                                    className="btn"
                                    style={{ flex: 1, display: 'flex', justifyContent: 'center', alignItems: 'center', gap: '8px', backgroundColor: '#e8f5e9', color: '#2e7d32', border: '1px solid #c8e6c9' }}
                                >
                                    <ExternalLink size={16} /> عرض الموقع على الخريطة
                                </a>
                            )}
                        </div>

                        {selectedMerchant.accountStatus === 'pending' && (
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
                            <button className="btn" onClick={() => setSelectedMerchant(null)}>
                                إغلاق
                            </button>
                            {selectedMerchant.accountStatus === 'pending' && (
                                <>
                                    <button
                                        className="btn btn-success"
                                        onClick={() => approveMerchant(selectedMerchant)}
                                    >
                                        <CheckCircle size={16} /> موافقة
                                    </button>
                                    <button
                                        className="btn btn-danger"
                                        onClick={() => rejectMerchant(selectedMerchant)}
                                    >
                                        <XCircle size={16} /> رفض
                                    </button>
                                </>
                            )}
                            {selectedMerchant.accountStatus === 'approved' && (
                                <button
                                    className="btn btn-warning"
                                    onClick={() => banMerchant(selectedMerchant)}
                                >
                                    <ShieldOff size={16} /> حظر التاجر
                                </button>
                            )}
                            {selectedMerchant.accountStatus === 'banned' && (
                                <button
                                    className="btn btn-success"
                                    onClick={() => unbanMerchant(selectedMerchant)}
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
