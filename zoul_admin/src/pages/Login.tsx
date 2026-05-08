import { useState } from 'react';
import { api, setToken } from '../lib/api';
import { useNavigate } from 'react-router-dom';
import { LogIn, AlertCircle } from 'lucide-react';

export default function Login() {
    const [email, setEmail] = useState('');
    const [password, setPassword] = useState('');
    const [error, setError] = useState('');
    const [loading, setLoading] = useState(false);
    const navigate = useNavigate();

    const handleLogin = async (e: React.FormEvent) => {
        e.preventDefault();
        setLoading(true);
        setError('');

        try {
            const data = await api.post('/admin/login', { email, password });
            if (data.success && data.token) {
                setToken(data.token);
                navigate('/');
            } else {
                setError(data.error || 'حدث خطأ في تسجيل الدخول');
            }
        } catch (err: any) {
            console.error('Login error:', err);
            setError('حدث خطأ في تسجيل الدخول. تأكد من صحة البيانات.');
        } finally {
            setLoading(false);
        }
    };

    return (
        <div style={{
            display: 'flex',
            justifyContent: 'center',
            alignItems: 'center',
            height: '100vh',
            background: 'var(--bg-secondary)'
        }}>
            <div style={{
                background: 'var(--bg-primary)',
                padding: '40px',
                borderRadius: '16px',
                boxShadow: '0 4px 6px -1px rgb(0 0 0 / 0.1)',
                width: '100%',
                maxWidth: '400px',
                textAlign: 'center'
            }}>
                <div style={{ marginBottom: '24px' }}>
                    <div style={{
                        fontSize: '32px',
                        marginBottom: '8px'
                    }}>🛒</div>
                    <h1 style={{
                        fontSize: '24px',
                        fontWeight: 'bold',
                        color: 'var(--text-primary)'
                    }}>زول ماركت</h1>
                    <p style={{ color: 'var(--text-secondary)' }}>لوحة تحكم المسؤول</p>
                </div>

                <form onSubmit={handleLogin}>
                    <div style={{ marginBottom: '16px', textAlign: 'right' }}>
                        <label style={{ display: 'block', marginBottom: '8px', color: 'var(--text-primary)' }}>البريد الإلكتروني</label>
                        <input
                            type="text"
                            value={email}
                            onChange={(e) => setEmail(e.target.value)}
                            required
                            style={{
                                width: '100%',
                                padding: '12px',
                                borderRadius: '8px',
                                border: '1px solid var(--border-color)',
                                background: 'var(--bg-secondary)',
                                color: 'var(--text-primary)',
                                outline: 'none'
                            }}
                            placeholder="admin@zoulmarket.com"
                        />
                    </div>

                    <div style={{ marginBottom: '24px', textAlign: 'right' }}>
                        <label style={{ display: 'block', marginBottom: '8px', color: 'var(--text-primary)' }}>كلمة المرور</label>
                        <input
                            type="password"
                            value={password}
                            onChange={(e) => setPassword(e.target.value)}
                            required
                            style={{
                                width: '100%',
                                padding: '12px',
                                borderRadius: '8px',
                                border: '1px solid var(--border-color)',
                                background: 'var(--bg-secondary)',
                                color: 'var(--text-primary)',
                                outline: 'none'
                            }}
                            placeholder="••••••••"
                        />
                    </div>

                    {error && (
                        <div style={{
                            padding: '12px',
                            background: '#fee2e2',
                            color: '#991b1b',
                            borderRadius: '8px',
                            marginBottom: '24px',
                            display: 'flex',
                            alignItems: 'center',
                            gap: '8px',
                            fontSize: '14px'
                        }}>
                            <AlertCircle size={16} />
                            {error}
                        </div>
                    )}

                    <button
                        type="submit"
                        disabled={loading}
                        style={{
                            width: '100%',
                            padding: '12px',
                            background: 'var(--primary)',
                            color: 'white',
                            border: 'none',
                            borderRadius: '8px',
                            fontWeight: 'bold',
                            cursor: loading ? 'not-allowed' : 'pointer',
                            display: 'flex',
                            justifyContent: 'center',
                            alignItems: 'center',
                            gap: '8px',
                            opacity: loading ? 0.7 : 1
                        }}
                    >
                        {loading ? 'جاري الدخول...' : (
                            <>
                                <LogIn size={18} />
                                تسجيل الدخول
                            </>
                        )}
                    </button>
                </form>
            </div>
        </div>
    );
}
