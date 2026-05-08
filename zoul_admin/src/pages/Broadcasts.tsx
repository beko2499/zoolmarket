import { useState, useEffect } from 'react';
import { api } from '../lib/api';
import { Bell, Send, Clock, Trash2, Users, Store, Bike, CheckCircle, XCircle, Plus, X, Megaphone } from 'lucide-react';

interface Broadcast {
    _id: string;
    title: string;
    body: string;
    type: 'offer' | 'announcement' | 'scheduled';
    targetRoles: string[];
    imageUrl: string;
    scheduledAt: string | null;
    status: 'pending' | 'sent' | 'cancelled';
    sentAt: string | null;
    recipientCount: number;
    createdAt: string;
}

export default function Broadcasts() {
    const [broadcasts, setBroadcasts] = useState<Broadcast[]>([]);
    const [loading, setLoading] = useState(true);
    const [showForm, setShowForm] = useState(false);
    const [sending, setSending] = useState(false);
    const [success, setSuccess] = useState('');
    const [error, setError] = useState('');

    // Form state
    const [title, setTitle] = useState('');
    const [body, setBody] = useState('');
    const [type, setType] = useState<'offer' | 'announcement'>('announcement');
    const [targetRoles, setTargetRoles] = useState<string[]>(['user', 'merchant', 'courier']);
    const [scheduledAt, setScheduledAt] = useState('');

    useEffect(() => {
        loadBroadcasts();
    }, []);

    const loadBroadcasts = async () => {
        setLoading(true);
        try {
            const data = await api.get('/admin/broadcasts');
            if (data.success) {
                setBroadcasts(data.broadcasts);
            }
        } catch (err) {
            console.error(err);
        }
        setLoading(false);
    };

    const toggleRole = (role: string) => {
        setTargetRoles(prev =>
            prev.includes(role)
                ? prev.filter(r => r !== role)
                : [...prev, role]
        );
    };

    const handleSubmit = async () => {
        if (!title.trim() || !body.trim()) {
            setError('يرجى إدخال العنوان والنص');
            return;
        }
        if (targetRoles.length === 0) {
            setError('يرجى اختيار فئة واحدة على الأقل');
            return;
        }

        setSending(true);
        setError('');
        setSuccess('');

        try {
            const payload: any = { title, body, type, targetRoles };
            if (scheduledAt) {
                payload.scheduledAt = new Date(scheduledAt).toISOString();
            }

            const data = await api.post('/admin/broadcasts', payload);
            if (data.success) {
                setSuccess(data.message || 'تم الإرسال بنجاح!');
                setTitle('');
                setBody('');
                setScheduledAt('');
                setShowForm(false);
                loadBroadcasts();
            } else {
                setError(data.error || 'فشل الإرسال');
            }
        } catch (err) {
            setError('حدث خطأ أثناء الإرسال');
        }
        setSending(false);
    };

    const handleDelete = async (id: string, status: string) => {
        const confirmMsg = status === 'pending' ? 'هل تريد إلغاء هذا الإشعار المجدول؟' : 'هل تريد حذف هذا الإشعار؟';
        if (!confirm(confirmMsg)) return;

        try {
            const data = await api.del(`/admin/broadcasts/${id}`);
            if (data.success) {
                setSuccess(data.message);
                loadBroadcasts();
            }
        } catch (err) {
            setError('فشل الحذف');
        }
    };

    const getRoleLabel = (role: string) => {
        switch (role) {
            case 'user': return 'مستخدمين';
            case 'merchant': return 'تجار';
            case 'courier': return 'مناديب';
            default: return role;
        }
    };

    const getRoleIcon = (role: string) => {
        switch (role) {
            case 'user': return <Users size={14} />;
            case 'merchant': return <Store size={14} />;
            case 'courier': return <Bike size={14} />;
            default: return null;
        }
    };

    const getStatusBadge = (status: string) => {
        switch (status) {
            case 'sent': return <span className="badge badge-success">تم الإرسال</span>;
            case 'pending': return <span className="badge badge-warning">مجدول</span>;
            case 'cancelled': return <span className="badge badge-danger">ملغي</span>;
            default: return null;
        }
    };

    const getTypeLabel = (type: string) => {
        return type === 'offer' ? '🎁 عرض' : '📢 إعلان';
    };

    const formatDate = (dateStr: string) => {
        return new Date(dateStr).toLocaleString('ar-SA', {
            year: 'numeric', month: 'short', day: 'numeric',
            hour: '2-digit', minute: '2-digit',
        });
    };

    return (
        <div>
            <div className="header">
                <h1 className="page-title">الإشعارات</h1>
                <button
                    className="btn btn-primary"
                    onClick={() => { setShowForm(!showForm); setError(''); setSuccess(''); }}
                    style={{ display: 'flex', alignItems: 'center', gap: 8 }}
                >
                    {showForm ? <X size={18} /> : <Plus size={18} />}
                    {showForm ? 'إغلاق' : 'إشعار جديد'}
                </button>
            </div>

            {/* رسائل النجاح والخطأ */}
            {success && (
                <div style={{ marginBottom: 16, padding: 12, background: '#dcfce7', color: '#16a34a', borderRadius: 8, display: 'flex', alignItems: 'center', gap: 8 }}>
                    <CheckCircle size={18} />
                    {success}
                </div>
            )}
            {error && (
                <div style={{ marginBottom: 16, padding: 12, background: '#fee2e2', color: '#dc2626', borderRadius: 8, display: 'flex', alignItems: 'center', gap: 8 }}>
                    <XCircle size={18} />
                    {error}
                </div>
            )}

            {/* نموذج الإنشاء */}
            {showForm && (
                <div className="table-container" style={{ marginBottom: 24 }}>
                    <h3 style={{ marginBottom: 16, display: 'flex', alignItems: 'center', gap: 8 }}>
                        <Megaphone size={20} />
                        إنشاء إشعار جديد
                    </h3>

                    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
                        {/* نوع الإشعار */}
                        <div>
                            <label style={{ display: 'block', marginBottom: 8, fontWeight: 500, color: 'var(--text-secondary)' }}>نوع الإشعار</label>
                            <div style={{ display: 'flex', gap: 12 }}>
                                <button
                                    className={`btn ${type === 'announcement' ? 'btn-primary' : ''}`}
                                    onClick={() => setType('announcement')}
                                    style={{ display: 'flex', alignItems: 'center', gap: 6, flex: 1, justifyContent: 'center' }}
                                >
                                    📢 إعلان
                                </button>
                                <button
                                    className={`btn ${type === 'offer' ? 'btn-primary' : ''}`}
                                    onClick={() => setType('offer')}
                                    style={{ display: 'flex', alignItems: 'center', gap: 6, flex: 1, justifyContent: 'center' }}
                                >
                                    🎁 عرض
                                </button>
                            </div>
                        </div>

                        {/* العنوان */}
                        <div>
                            <label style={{ display: 'block', marginBottom: 8, fontWeight: 500, color: 'var(--text-secondary)' }}>العنوان</label>
                            <input
                                type="text"
                                placeholder="عنوان الإشعار"
                                value={title}
                                onChange={e => setTitle(e.target.value)}
                                style={{
                                    width: '100%', padding: '12px 16px',
                                    border: '1px solid var(--border)', borderRadius: 8,
                                    fontSize: 16, boxSizing: 'border-box',
                                }}
                            />
                        </div>

                        {/* النص */}
                        <div>
                            <label style={{ display: 'block', marginBottom: 8, fontWeight: 500, color: 'var(--text-secondary)' }}>النص</label>
                            <textarea
                                placeholder="نص الإشعار..."
                                value={body}
                                onChange={e => setBody(e.target.value)}
                                rows={3}
                                style={{
                                    width: '100%', padding: '12px 16px',
                                    border: '1px solid var(--border)', borderRadius: 8,
                                    fontSize: 14, resize: 'vertical', boxSizing: 'border-box',
                                    fontFamily: 'inherit',
                                }}
                            />
                        </div>

                        {/* الفئة المستهدفة */}
                        <div>
                            <label style={{ display: 'block', marginBottom: 8, fontWeight: 500, color: 'var(--text-secondary)' }}>الفئة المستهدفة</label>
                            <div style={{ display: 'flex', gap: 12 }}>
                                {(['user', 'merchant', 'courier'] as const).map(role => (
                                    <button
                                        key={role}
                                        className={`btn ${targetRoles.includes(role) ? 'btn-primary' : ''}`}
                                        onClick={() => toggleRole(role)}
                                        style={{ display: 'flex', alignItems: 'center', gap: 6, flex: 1, justifyContent: 'center' }}
                                    >
                                        {getRoleIcon(role)}
                                        {getRoleLabel(role)}
                                    </button>
                                ))}
                            </div>
                        </div>

                        {/* الجدولة */}
                        <div>
                            <label style={{ display: 'block', marginBottom: 8, fontWeight: 500, color: 'var(--text-secondary)' }}>
                                <Clock size={14} style={{ verticalAlign: 'middle', marginLeft: 4 }} />
                                جدولة (اختياري — اتركه فارغاً للإرسال الفوري)
                            </label>
                            <input
                                type="datetime-local"
                                value={scheduledAt}
                                onChange={e => setScheduledAt(e.target.value)}
                                style={{
                                    width: '100%', padding: '12px 16px',
                                    border: '1px solid var(--border)', borderRadius: 8,
                                    fontSize: 14, boxSizing: 'border-box',
                                }}
                            />
                        </div>

                        {/* زر الإرسال */}
                        <button
                            onClick={handleSubmit}
                            disabled={sending}
                            className="btn btn-primary"
                            style={{
                                display: 'flex', alignItems: 'center', justifyContent: 'center',
                                gap: 8, padding: '14px 24px', fontSize: 16,
                            }}
                        >
                            {scheduledAt ? <Clock size={20} /> : <Send size={20} />}
                            {sending ? 'جاري الإرسال...' : scheduledAt ? 'جدولة الإشعار' : 'إرسال الآن'}
                        </button>
                    </div>
                </div>
            )}

            {/* قائمة الإشعارات السابقة */}
            <div className="table-container">
                <h3 style={{ marginBottom: 16, display: 'flex', alignItems: 'center', gap: 8 }}>
                    <Bell size={20} />
                    سجل الإشعارات
                </h3>

                {loading ? (
                    <div className="empty-state">
                        <p>جاري التحميل...</p>
                    </div>
                ) : broadcasts.length === 0 ? (
                    <div className="empty-state">
                        <Megaphone size={48} color="var(--text-secondary)" />
                        <p style={{ marginTop: 16 }}>لا توجد إشعارات بعد</p>
                    </div>
                ) : (
                    <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                        {broadcasts.map(b => (
                            <div
                                key={b._id}
                                style={{
                                    padding: 16,
                                    background: 'var(--bg-secondary)',
                                    borderRadius: 12,
                                    border: '1px solid var(--border)',
                                }}
                            >
                                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 8 }}>
                                    <div style={{ flex: 1 }}>
                                        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 4 }}>
                                            <span style={{ fontWeight: 'bold', fontSize: 16 }}>{b.title}</span>
                                            {getStatusBadge(b.status)}
                                            <span style={{ fontSize: 12, color: 'var(--text-secondary)' }}>{getTypeLabel(b.type)}</span>
                                        </div>
                                        <p style={{ color: 'var(--text-secondary)', fontSize: 14, margin: 0 }}>{b.body}</p>
                                    </div>
                                    {(b.status === 'pending' || b.status === 'sent') && (
                                        <button
                                            onClick={() => handleDelete(b._id, b.status)}
                                            style={{
                                                background: 'transparent', border: 'none', cursor: 'pointer',
                                                color: '#dc2626', padding: 4,
                                            }}
                                            title={b.status === 'pending' ? 'إلغاء' : 'حذف'}
                                        >
                                            <Trash2 size={18} />
                                        </button>
                                    )}
                                </div>

                                <div style={{ display: 'flex', gap: 16, flexWrap: 'wrap', fontSize: 13, color: 'var(--text-secondary)' }}>
                                    {/* الفئات */}
                                    <span style={{ display: 'flex', alignItems: 'center', gap: 4 }}>
                                        <Users size={14} />
                                        {b.targetRoles.map(r => getRoleLabel(r)).join(' + ')}
                                    </span>

                                    {/* عدد المستلمين */}
                                    {b.status === 'sent' && (
                                        <span>📬 {b.recipientCount} مستلم</span>
                                    )}

                                    {/* الموعد */}
                                    {b.scheduledAt && b.status === 'pending' && (
                                        <span style={{ display: 'flex', alignItems: 'center', gap: 4 }}>
                                            <Clock size={14} />
                                            {formatDate(b.scheduledAt)}
                                        </span>
                                    )}

                                    {/* تاريخ الإرسال */}
                                    {b.sentAt && (
                                        <span>✅ أُرسل: {formatDate(b.sentAt)}</span>
                                    )}

                                    {/* تاريخ الإنشاء */}
                                    <span>📅 {formatDate(b.createdAt)}</span>
                                </div>
                            </div>
                        ))}
                    </div>
                )}
            </div>
        </div>
    );
}
