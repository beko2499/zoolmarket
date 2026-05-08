import { useState } from 'react';
import { api } from '../lib/api';
import { Search, Wallet, Plus, User, Store, Bike, History, CheckCircle, XCircle } from 'lucide-react';

interface UserData {
    uid: string;
    name: string;
    email: string;
    phone?: string;
    role: 'user' | 'merchant' | 'courier';
    walletId: string;
    walletBalance: number;
    lockedAmount: number;
}

interface Transaction {
    id: string;
    amount: number;
    type: 'credit' | 'debit';
    description: string;
    createdAt: Date;
}

export default function Wallets() {
    const [searchId, setSearchId] = useState('');
    const [user, setUser] = useState<UserData | null>(null);
    const [transactions, setTransactions] = useState<Transaction[]>([]);
    const [loading, setLoading] = useState(false);
    const [error, setError] = useState('');
    const [success, setSuccess] = useState('');
    const [rechargeAmount, setRechargeAmount] = useState('');
    const [rechargeNote, setRechargeNote] = useState('');
    const [isRecharging, setIsRecharging] = useState(false);

    const searchUser = async () => {
        if (!searchId.trim()) {
            setError('يرجى إدخال معرف المحفظة');
            return;
        }

        setLoading(true);
        setError('');
        setSuccess('');
        setUser(null);
        setTransactions([]);

        try {
            const data = await api.get(`/admin/wallets/search?walletId=${searchId.trim().toUpperCase()}`);

            if (data.success) {
                setUser(data.user);
                setTransactions(data.transactions.map((tx: any) => ({
                    ...tx,
                    createdAt: new Date(tx.createdAt),
                })));
            } else {
                setError(data.error || 'لم يتم العثور على مستخدم');
            }
        } catch (err: any) {
            console.error(err);
            if (err.message !== 'Unauthorized') {
                setError('حدث خطأ أثناء البحث');
            }
        }

        setLoading(false);
    };

    const rechargeWallet = async () => {
        if (!user) return;

        const amount = parseFloat(rechargeAmount);
        if (isNaN(amount) || amount <= 0) {
            setError('يرجى إدخال مبلغ صحيح');
            return;
        }

        setIsRecharging(true);
        setError('');
        setSuccess('');

        try {
            const data = await api.post('/admin/wallets/recharge', {
                userId: user.uid,
                amount,
                note: rechargeNote || 'شحن من الإدارة',
            });

            if (data.success) {
                // تحديث البيانات المحلية
                setUser({
                    ...user,
                    walletBalance: data.newBalance,
                });

                setTransactions([
                    {
                        id: Date.now().toString(),
                        amount: amount,
                        type: 'credit' as const,
                        description: rechargeNote || 'شحن من الإدارة',
                        createdAt: new Date(),
                    },
                    ...transactions,
                ].slice(0, 10));

                setSuccess(data.message || `تم شحن ${amount} ج.س بنجاح`);
                setRechargeAmount('');
                setRechargeNote('');
            } else {
                setError(data.error || 'فشل في شحن المحفظة');
            }
        } catch (err) {
            console.error(err);
            setError('فشل في شحن المحفظة');
        }

        setIsRecharging(false);
    };

    const getRoleIcon = (role: string) => {
        switch (role) {
            case 'merchant': return <Store size={20} />;
            case 'courier': return <Bike size={20} />;
            default: return <User size={20} />;
        }
    };

    const getRoleName = (role: string) => {
        switch (role) {
            case 'merchant': return 'تاجر';
            case 'courier': return 'مندوب';
            default: return 'مستخدم';
        }
    };

    return (
        <div>
            <div className="header">
                <h1 className="page-title">المحافظ</h1>
            </div>

            {/* البحث */}
            <div className="table-container" style={{ marginBottom: 24 }}>
                <h3 style={{ marginBottom: 16, display: 'flex', alignItems: 'center', gap: 8 }}>
                    <Search size={20} />
                    البحث بمعرف المحفظة
                </h3>
                <div style={{ display: 'flex', gap: 12 }}>
                    <input
                        type="text"
                        placeholder="أدخل معرف المحفظة (مثال: ZM123456)"
                        value={searchId}
                        onChange={(e) => setSearchId(e.target.value.toUpperCase())}
                        onKeyPress={(e) => e.key === 'Enter' && searchUser()}
                        style={{
                            flex: 1,
                            padding: '12px 16px',
                            border: '1px solid var(--border)',
                            borderRadius: 8,
                            fontSize: 16,
                            direction: 'ltr',
                            textAlign: 'center',
                            letterSpacing: 2,
                            fontWeight: 'bold',
                        }}
                    />
                    <button
                        onClick={searchUser}
                        disabled={loading}
                        className="btn btn-primary"
                        style={{ display: 'flex', alignItems: 'center', gap: 8 }}
                    >
                        <Search size={18} />
                        {loading ? 'جاري البحث...' : 'بحث'}
                    </button>
                </div>

                {error && (
                    <div style={{ marginTop: 16, padding: 12, background: '#fee2e2', color: '#dc2626', borderRadius: 8, display: 'flex', alignItems: 'center', gap: 8 }}>
                        <XCircle size={18} />
                        {error}
                    </div>
                )}

                {success && (
                    <div style={{ marginTop: 16, padding: 12, background: '#dcfce7', color: '#16a34a', borderRadius: 8, display: 'flex', alignItems: 'center', gap: 8 }}>
                        <CheckCircle size={18} />
                        {success}
                    </div>
                )}
            </div>

            {/* بيانات المستخدم */}
            {user && (
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 24 }}>
                    {/* بطاقة المستخدم */}
                    <div className="table-container">
                        <h3 style={{ marginBottom: 16, display: 'flex', alignItems: 'center', gap: 8 }}>
                            {getRoleIcon(user.role)}
                            بيانات المستخدم
                        </h3>

                        <div style={{ marginBottom: 20 }}>
                            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 12 }}>
                                <span style={{ color: 'var(--text-secondary)' }}>الاسم:</span>
                                <span style={{ fontWeight: 'bold' }}>{user.name}</span>
                            </div>
                            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 12 }}>
                                <span style={{ color: 'var(--text-secondary)' }}>البريد:</span>
                                <span>{user.email}</span>
                            </div>
                            {user.phone && (
                                <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 12 }}>
                                    <span style={{ color: 'var(--text-secondary)' }}>الهاتف:</span>
                                    <span dir="ltr">{user.phone}</span>
                                </div>
                            )}
                            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 12 }}>
                                <span style={{ color: 'var(--text-secondary)' }}>نوع الحساب:</span>
                                <span className={`badge badge-${user.role === 'merchant' ? 'info' : user.role === 'courier' ? 'warning' : 'success'}`}>
                                    {getRoleName(user.role)}
                                </span>
                            </div>
                            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 12 }}>
                                <span style={{ color: 'var(--text-secondary)' }}>معرف المحفظة:</span>
                                <span style={{ fontWeight: 'bold', letterSpacing: 2, direction: 'ltr' }}>{user.walletId}</span>
                            </div>
                        </div>

                        {/* الرصيد */}
                        <div style={{
                            background: 'linear-gradient(135deg, var(--primary), var(--primary-hover))',
                            borderRadius: 16,
                            padding: 20,
                            color: 'white',
                            marginBottom: 20,
                        }}>
                            <div style={{ opacity: 0.8, marginBottom: 8 }}>الرصيد الحالي</div>
                            <div style={{ fontSize: 32, fontWeight: 'bold' }}>
                                {user.walletBalance.toLocaleString()} <span style={{ fontSize: 16 }}>ج.س</span>
                            </div>
                            {user.lockedAmount > 0 && (
                                <div style={{ opacity: 0.8, marginTop: 8, fontSize: 14 }}>
                                    محجوز: {user.lockedAmount.toLocaleString()} ج.س
                                </div>
                            )}
                        </div>

                        {/* شحن المحفظة */}
                        <h4 style={{ marginBottom: 12, display: 'flex', alignItems: 'center', gap: 8 }}>
                            <Plus size={18} />
                            شحن المحفظة
                        </h4>
                        <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                            <input
                                type="number"
                                placeholder="المبلغ (ج.س)"
                                value={rechargeAmount}
                                onChange={(e) => setRechargeAmount(e.target.value)}
                                style={{
                                    padding: '12px 16px',
                                    border: '1px solid var(--border)',
                                    borderRadius: 8,
                                    fontSize: 16,
                                }}
                            />
                            <input
                                type="text"
                                placeholder="ملاحظة (اختياري)"
                                value={rechargeNote}
                                onChange={(e) => setRechargeNote(e.target.value)}
                                style={{
                                    padding: '12px 16px',
                                    border: '1px solid var(--border)',
                                    borderRadius: 8,
                                    fontSize: 14,
                                }}
                            />
                            <button
                                onClick={rechargeWallet}
                                disabled={isRecharging || !rechargeAmount}
                                className="btn btn-primary"
                                style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8 }}
                            >
                                <Wallet size={18} />
                                {isRecharging ? 'جاري الشحن...' : 'شحن المحفظة'}
                            </button>
                        </div>
                    </div>

                    {/* المعاملات الأخيرة */}
                    <div className="table-container">
                        <h3 style={{ marginBottom: 16, display: 'flex', alignItems: 'center', gap: 8 }}>
                            <History size={20} />
                            المعاملات الأخيرة
                        </h3>

                        {transactions.length === 0 ? (
                            <div className="empty-state">
                                <History size={48} color="var(--text-secondary)" />
                                <p style={{ marginTop: 16 }}>لا توجد معاملات</p>
                            </div>
                        ) : (
                            <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                                {transactions.map((tx) => (
                                    <div
                                        key={tx.id}
                                        style={{
                                            display: 'flex',
                                            justifyContent: 'space-between',
                                            alignItems: 'center',
                                            padding: 12,
                                            background: 'var(--bg-secondary)',
                                            borderRadius: 8,
                                        }}
                                    >
                                        <div>
                                            <div style={{ fontWeight: 500 }}>{tx.description}</div>
                                            <div style={{ fontSize: 12, color: 'var(--text-secondary)' }}>
                                                {tx.createdAt.toLocaleDateString('ar-SA')}
                                            </div>
                                        </div>
                                        <div style={{
                                            fontWeight: 'bold',
                                            color: tx.type === 'credit' ? '#16a34a' : '#dc2626',
                                        }}>
                                            {tx.type === 'credit' ? '+' : '-'}{Math.abs(tx.amount).toLocaleString()} ج.س
                                        </div>
                                    </div>
                                ))}
                            </div>
                        )}
                    </div>
                </div>
            )}

            {/* حالة فارغة */}
            {!user && !loading && !error && (
                <div className="table-container">
                    <div className="empty-state">
                        <Wallet size={64} color="var(--text-secondary)" />
                        <p style={{ marginTop: 16, fontSize: 18 }}>ابحث بمعرف المحفظة لشحن رصيد المستخدم</p>
                        <p style={{ marginTop: 8, color: 'var(--text-secondary)' }}>
                            معرف المحفظة يبدأ بـ ZM متبوعاً بـ 6 أرقام
                        </p>
                    </div>
                </div>
            )}
        </div>
    );
}
