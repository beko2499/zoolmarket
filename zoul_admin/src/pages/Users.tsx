import { useState, useEffect } from 'react';
import { api } from '../lib/api';
import type { User } from '../types';
import { Users, Eye, Search, X, Mail, Phone, MapPin, Calendar, Wallet, CreditCard, ShoppingBag } from 'lucide-react';

export default function UsersPage() {
    const [users, setUsers] = useState<User[]>([]);
    const [loading, setLoading] = useState(true);
    const [searchQuery, setSearchQuery] = useState('');
    const [selectedUser, setSelectedUser] = useState<User | null>(null);

    useEffect(() => {
        loadUsers();
    }, []);

    const loadUsers = async () => {
        setLoading(true);
        try {
            const data = await api.get('/admin/users?role=user');
            if (data.success) {
                const mapped = data.users.map((u: any) => ({
                    ...u,
                    uid: u._id,
                    createdAt: new Date(u.createdAt),
                }));
                setUsers(mapped);
            }
        } catch (error) {
            console.error('Error loading users:', error);
        } finally {
            setLoading(false);
        }
    };

    const filteredUsers = users.filter(user => {
        if (!searchQuery.trim()) return true;
        const q = searchQuery.toLowerCase();
        return (
            (user.name || '').toLowerCase().includes(q) ||
            (user.phone || '').includes(q) ||
            (user.email || '').toLowerCase().includes(q) ||
            (user.city || '').toLowerCase().includes(q)
        );
    });

    const formatDate = (date: Date) => {
        return new Intl.DateTimeFormat('ar-SD', {
            year: 'numeric',
            month: 'long',
            day: 'numeric',
            hour: '2-digit',
            minute: '2-digit',
        }).format(date);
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
        display: 'flex' as const,
        alignItems: 'center' as const,
        gap: 8,
        borderBottom: '2px solid #e8e8e8',
        paddingBottom: 10,
    };

    const infoRowStyle = {
        display: 'flex' as const,
        justifyContent: 'space-between' as const,
        padding: '10px 0',
        borderBottom: '1px solid #f0f0f0',
        fontSize: 14,
    };

    return (
        <div>
            <div className="header">
                <h1 className="page-title">
                    <Users size={28} style={{ marginLeft: 12 }} />
                    المستخدمين
                </h1>
                <span style={{ color: 'var(--text-secondary)', fontSize: 14 }}>
                    {users.length} مستخدم مسجل
                </span>
            </div>

            {/* Search Bar */}
            <div style={{
                marginBottom: 24,
                position: 'relative',
            }}>
                <div style={{
                    display: 'flex',
                    alignItems: 'center',
                    background: 'var(--card)',
                    border: '2px solid var(--border)',
                    borderRadius: 12,
                    padding: '0 16px',
                    transition: 'border-color 0.2s',
                }}>
                    <Search size={20} color="var(--text-secondary)" />
                    <input
                        type="text"
                        placeholder="بحث بالاسم، الهاتف، البريد، أو المدينة..."
                        value={searchQuery}
                        onChange={e => setSearchQuery(e.target.value)}
                        style={{
                            flex: 1,
                            border: 'none',
                            outline: 'none',
                            padding: '14px 12px',
                            fontSize: 14,
                            background: 'transparent',
                            color: 'var(--text)',
                        }}
                    />
                    {searchQuery && (
                        <button
                            onClick={() => setSearchQuery('')}
                            style={{ background: 'none', border: 'none', cursor: 'pointer', padding: 4 }}
                        >
                            <X size={18} color="var(--text-secondary)" />
                        </button>
                    )}
                </div>
            </div>

            {/* Table */}
            <div className="table-container">
                <table>
                    <thead>
                        <tr>
                            <th>الصورة</th>
                            <th>الاسم</th>
                            <th>الهاتف</th>
                            <th>البريد</th>
                            <th>المدينة</th>
                            <th>الرصيد</th>
                            <th>تاريخ التسجيل</th>
                            <th>الإجراءات</th>
                        </tr>
                    </thead>
                    <tbody>
                        {loading ? (
                            <tr>
                                <td colSpan={8}>
                                    <div className="loading">
                                        <div className="spinner"></div>
                                    </div>
                                </td>
                            </tr>
                        ) : filteredUsers.length === 0 ? (
                            <tr>
                                <td colSpan={8}>
                                    <div className="empty-state">
                                        {searchQuery ? 'لا توجد نتائج للبحث' : 'لا يوجد مستخدمين'}
                                    </div>
                                </td>
                            </tr>
                        ) : (
                            filteredUsers.map(user => (
                                <tr key={user.uid} style={{ cursor: 'pointer' }} onClick={() => setSelectedUser(user)}>
                                    <td>
                                        {user.profileImage ? (
                                            <img
                                                src={user.profileImage}
                                                alt=""
                                                style={{
                                                    width: 40, height: 40, borderRadius: '50%',
                                                    objectFit: 'cover', border: '2px solid var(--border)',
                                                }}
                                            />
                                        ) : (
                                            <div style={{
                                                width: 40, height: 40, borderRadius: '50%',
                                                background: 'var(--bg)', display: 'flex',
                                                alignItems: 'center', justifyContent: 'center',
                                                border: '2px solid var(--border)',
                                                color: 'var(--text-secondary)', fontWeight: 'bold',
                                                fontSize: 16,
                                            }}>
                                                {(user.name || '?').charAt(0)}
                                            </div>
                                        )}
                                    </td>
                                    <td style={{ fontWeight: 600 }}>{user.name || 'بدون اسم'}</td>
                                    <td dir="ltr" style={{ textAlign: 'right' }}>{user.phone || '-'}</td>
                                    <td>{user.email || '-'}</td>
                                    <td>{user.city || '-'}</td>
                                    <td style={{ fontWeight: 600 }}>{user.walletBalance?.toFixed(0) || '0'} ج.س</td>
                                    <td style={{ fontSize: 13, color: 'var(--text-secondary)' }}>
                                        {formatDate(user.createdAt)}
                                    </td>
                                    <td>
                                        <button
                                            className="btn btn-primary"
                                            onClick={e => { e.stopPropagation(); setSelectedUser(user); }}
                                            title="عرض التفاصيل"
                                        >
                                            <Eye size={16} />
                                        </button>
                                    </td>
                                </tr>
                            ))
                        )}
                    </tbody>
                </table>
            </div>

            {/* User Details Modal */}
            {selectedUser && (
                <div className="modal-overlay" onClick={() => setSelectedUser(null)}>
                    <div
                        className="modal"
                        onClick={e => e.stopPropagation()}
                        style={{ maxWidth: 600, maxHeight: '90vh', overflowY: 'auto' }}
                    >
                        <h2 className="modal-title" style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                            👤 تفاصيل المستخدم
                        </h2>

                        {/* Profile Header */}
                        <div style={{
                            display: 'flex', alignItems: 'center', gap: 16,
                            marginBottom: 20, padding: 16,
                            background: 'linear-gradient(135deg, #FFF3E0, #FFFBF5)',
                            borderRadius: 16,
                        }}>
                            {selectedUser.profileImage ? (
                                <img
                                    src={selectedUser.profileImage}
                                    alt=""
                                    style={{
                                        width: 72, height: 72, borderRadius: '50%',
                                        objectFit: 'cover', border: '3px solid #F5A623',
                                    }}
                                />
                            ) : (
                                <div style={{
                                    width: 72, height: 72, borderRadius: '50%',
                                    background: '#F5A623', display: 'flex',
                                    alignItems: 'center', justifyContent: 'center',
                                    color: 'white', fontSize: 28, fontWeight: 'bold',
                                }}>
                                    {(selectedUser.name || '?').charAt(0)}
                                </div>
                            )}
                            <div>
                                <h3 style={{ margin: 0, fontSize: 20 }}>
                                    {selectedUser.name || 'بدون اسم'}
                                </h3>
                                <span style={{ color: '#888', fontSize: 13 }}>
                                    {selectedUser.phone || 'بدون رقم'}
                                </span>
                                <div style={{ marginTop: 4 }}>
                                    <span className={`badge badge-${selectedUser.accountStatus}`}>
                                        {selectedUser.accountStatus === 'approved' && 'نشط'}
                                        {selectedUser.accountStatus === 'pending' && 'معلق'}
                                        {selectedUser.accountStatus === 'banned' && '🚫 محظور'}
                                        {selectedUser.accountStatus === 'guest' && 'زائر'}
                                    </span>
                                </div>
                            </div>
                        </div>

                        {/* Personal Info */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                <Users size={18} /> المعلومات الشخصية
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <Users size={14} /> الاسم
                                </span>
                                <strong>{selectedUser.name || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <Phone size={14} /> الهاتف
                                </span>
                                <strong dir="ltr">{selectedUser.phone || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <Mail size={14} /> البريد الإلكتروني
                                </span>
                                <strong>{selectedUser.email || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <MapPin size={14} /> المدينة
                                </span>
                                <strong>{selectedUser.city || 'غير محدد'}</strong>
                            </div>
                            <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <Calendar size={14} /> تاريخ التسجيل
                                </span>
                                <strong>{formatDate(selectedUser.createdAt)}</strong>
                            </div>
                        </div>

                        {/* Wallet Info */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                <Wallet size={18} /> المحفظة
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <CreditCard size={14} /> رقم المحفظة
                                </span>
                                <strong dir="ltr">{(selectedUser as any).walletId || 'غير محدد'}</strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <Wallet size={14} /> الرصيد المتاح
                                </span>
                                <strong style={{ color: '#22c55e', fontSize: 16 }}>
                                    {selectedUser.walletBalance?.toFixed(2) || '0.00'} ج.س
                                </strong>
                            </div>
                            <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                <span style={{ color: '#666', display: 'flex', alignItems: 'center', gap: 6 }}>
                                    <ShoppingBag size={14} /> الرصيد المحجوز
                                </span>
                                <strong style={{ color: '#f59e0b' }}>
                                    {selectedUser.lockedAmount?.toFixed(2) || '0.00'} ج.س
                                </strong>
                            </div>
                        </div>

                        {/* Account Info */}
                        <div style={sectionStyle}>
                            <div style={sectionTitleStyle}>
                                ⚙️ معلومات الحساب
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>الدور</span>
                                <strong>
                                    {selectedUser.role === 'user' && 'مستخدم'}
                                    {selectedUser.role === 'merchant' && 'تاجر'}
                                    {selectedUser.role === 'courier' && 'مندوب'}
                                </strong>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>حالة الحساب</span>
                                <span className={`badge badge-${selectedUser.accountStatus}`}>
                                    {selectedUser.accountStatus === 'approved' && 'نشط'}
                                    {selectedUser.accountStatus === 'pending' && 'معلق'}
                                    {selectedUser.accountStatus === 'banned' && '🚫 محظور'}
                                    {selectedUser.accountStatus === 'guest' && 'زائر'}
                                    {selectedUser.accountStatus === 'rejected' && 'مرفوض'}
                                </span>
                            </div>
                            <div style={infoRowStyle}>
                                <span style={{ color: '#666' }}>التوثيق</span>
                                <strong style={{ color: selectedUser.isVerified ? '#22c55e' : '#ef4444' }}>
                                    {selectedUser.isVerified ? '✅ موثق' : '❌ غير موثق'}
                                </strong>
                            </div>
                            <div style={{ ...infoRowStyle, borderBottom: 'none' }}>
                                <span style={{ color: '#666' }}>معرف المستخدم</span>
                                <strong dir="ltr" style={{ fontSize: 12, color: '#999', fontFamily: 'monospace' }}>
                                    {selectedUser.uid}
                                </strong>
                            </div>
                        </div>

                        {/* Profile Image */}
                        {selectedUser.profileImage && (
                            <div style={sectionStyle}>
                                <div style={sectionTitleStyle}>
                                    📷 صورة الملف الشخصي
                                </div>
                                <div style={{ textAlign: 'center' }}>
                                    <img
                                        src={selectedUser.profileImage}
                                        alt="صورة الملف الشخصي"
                                        style={{
                                            maxWidth: 200, maxHeight: 200,
                                            borderRadius: 12, objectFit: 'cover',
                                            border: '2px solid #e0e0e0',
                                        }}
                                    />
                                </div>
                            </div>
                        )}

                        <div className="modal-actions">
                            <button className="btn" onClick={() => setSelectedUser(null)}>
                                إغلاق
                            </button>
                        </div>
                    </div>
                </div>
            )}
        </div>
    );
}
