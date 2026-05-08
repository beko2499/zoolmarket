import { useState, useEffect } from 'react';
import { api } from '../lib/api';
import { Users, Store, Bike, Package, Clock, CheckCircle } from 'lucide-react';

export default function Dashboard() {
    const [stats, setStats] = useState({
        users: 0,
        merchants: 0,
        pendingMerchants: 0,
        couriers: 0,
        pendingCouriers: 0,
        todayOrders: 0,
        pendingOrders: 0,
    });
    const [error, setError] = useState<string | null>(null);
    const [loading, setLoading] = useState(true);

    useEffect(() => {
        loadStats();
    }, []);

    const loadStats = async () => {
        try {
            setLoading(true);
            setError(null);
            const data = await api.get('/admin/stats');
            if (data.success) {
                setStats(data.stats);
            } else {
                setError(data.error || 'فشل جلب الإحصائيات');
            }
        } catch (error: any) {
            console.error('Error loading stats:', error);
            setError('حدث خطأ في تحميل البيانات.');
        } finally {
            setLoading(false);
        }
    };

    if (loading) {
        return (
            <div className="loading">
                <div className="spinner"></div>
            </div>
        );
    }

    if (error) {
        return (
            <div style={{ padding: 40, textAlign: 'center' }}>
                <div style={{ color: 'red', marginBottom: 20, fontSize: 18 }}>⚠️ {error}</div>
                <button
                    onClick={loadStats}
                    className="btn btn-primary"
                    style={{ background: 'var(--primary)', color: 'white', border: 'none', padding: '10px 20px', borderRadius: 8, cursor: 'pointer' }}
                >
                    إعادة المحاولة
                </button>
            </div>
        );
    }

    return (
        <div>
            <div className="header">
                <h1 className="page-title">لوحة التحكم</h1>
            </div>

            <div className="stats-grid">
                <div className="stat-card">
                    <div className="stat-label">
                        <Users size={18} style={{ marginLeft: 8 }} />
                        المستخدمين
                    </div>
                    <div className="stat-value primary">{stats.users}</div>
                </div>

                <div className="stat-card">
                    <div className="stat-label">
                        <Store size={18} style={{ marginLeft: 8 }} />
                        التجار
                    </div>
                    <div className="stat-value success">{stats.merchants}</div>
                    {stats.pendingMerchants > 0 && (
                        <div style={{ color: 'var(--warning)', fontSize: 14, marginTop: 4 }}>
                            {stats.pendingMerchants} في الانتظار
                        </div>
                    )}
                </div>

                <div className="stat-card">
                    <div className="stat-label">
                        <Bike size={18} style={{ marginLeft: 8 }} />
                        المندوبين
                    </div>
                    <div className="stat-value info">{stats.couriers}</div>
                    {stats.pendingCouriers > 0 && (
                        <div style={{ color: 'var(--warning)', fontSize: 14, marginTop: 4 }}>
                            {stats.pendingCouriers} في الانتظار
                        </div>
                    )}
                </div>

                <div className="stat-card">
                    <div className="stat-label">
                        <Package size={18} style={{ marginLeft: 8 }} />
                        طلبات اليوم
                    </div>
                    <div className="stat-value">{stats.todayOrders}</div>
                </div>

                <div className="stat-card">
                    <div className="stat-label">
                        <Clock size={18} style={{ marginLeft: 8 }} />
                        طلبات معلقة
                    </div>
                    <div className="stat-value warning">{stats.pendingOrders}</div>
                </div>
            </div>

            {/* Quick Actions */}
            <div className="table-container">
                <div className="table-header">
                    <h3 className="table-title">إجراءات سريعة</h3>
                </div>
                <div style={{ padding: 24 }}>
                    {stats.pendingMerchants > 0 && (
                        <div style={{
                            padding: 16,
                            background: '#fef3c7',
                            borderRadius: 12,
                            marginBottom: 12,
                            display: 'flex',
                            justifyContent: 'space-between',
                            alignItems: 'center'
                        }}>
                            <span>لديك {stats.pendingMerchants} تاجر في انتظار الموافقة</span>
                            <a href="/admin/merchants" className="btn btn-primary">مراجعة</a>
                        </div>
                    )}

                    {stats.pendingCouriers > 0 && (
                        <div style={{
                            padding: 16,
                            background: '#dbeafe',
                            borderRadius: 12,
                            display: 'flex',
                            justifyContent: 'space-between',
                            alignItems: 'center'
                        }}>
                            <span>لديك {stats.pendingCouriers} مندوب في انتظار الموافقة</span>
                            <a href="/admin/couriers" className="btn btn-primary">مراجعة</a>
                        </div>
                    )}

                    {stats.pendingMerchants === 0 && stats.pendingCouriers === 0 && (
                        <div className="empty-state">
                            <CheckCircle size={48} color="var(--success)" />
                            <p style={{ marginTop: 16 }}>لا توجد طلبات معلقة</p>
                        </div>
                    )}
                </div>
            </div>
        </div>
    );
}
