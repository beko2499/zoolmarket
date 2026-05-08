import { BrowserRouter, Routes, Route, NavLink, Navigate, useLocation } from 'react-router-dom';
import { LayoutDashboard, Users as UsersIcon, Store, Bike, Package, Wallet, Flag, Settings, LogOut, Bell } from 'lucide-react';
import { useState, useEffect } from 'react';
import { isLoggedIn, clearToken } from './lib/api';
import Dashboard from './pages/Dashboard';
import Merchants from './pages/Merchants';
import Couriers from './pages/Couriers';
import Wallets from './pages/Wallets';
import Orders from './pages/Orders';
import Login from './pages/Login';
import UsersPage from './pages/Users';
import Broadcasts from './pages/Broadcasts';
import './index.css';

function App() {
  return (
    <BrowserRouter basename="/admin">
      <Routes>
        <Route path="/login" element={<Login />} />
        <Route path="/*" element={<ProtectedLayout />} />
      </Routes>
    </BrowserRouter>
  );
}

function ProtectedLayout() {
  const [authenticated, setAuthenticated] = useState<boolean | null>(null);
  const location = useLocation();

  useEffect(() => {
    setAuthenticated(isLoggedIn());
  }, []);

  if (authenticated === null) {
    return (
      <div style={{
        display: 'flex',
        justifyContent: 'center',
        alignItems: 'center',
        height: '100vh',
        background: 'var(--bg-secondary)',
        color: 'var(--text-primary)'
      }}>
        جاري التحميل...
      </div>
    );
  }

  if (!authenticated) {
    return <Navigate to="/login" state={{ from: location }} replace />;
  }

  const handleLogout = () => {
    clearToken();
    setAuthenticated(false);
  };

  return (
    <div className="app">
      {/* Sidebar */}
      <aside className="sidebar">
        <div className="sidebar-logo">
          🛒 زول ماركت
        </div>
        <nav>
          <ul className="sidebar-nav">
            <li className="sidebar-item">
              <NavLink to="/" className={({ isActive }) => `sidebar-link ${isActive && location.pathname === '/' ? 'active' : ''}`}>
                <LayoutDashboard className="sidebar-icon" />
                لوحة التحكم
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/users" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <UsersIcon className="sidebar-icon" />
                المستخدمين
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/merchants" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <Store className="sidebar-icon" />
                التجار
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/couriers" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <Bike className="sidebar-icon" />
                المندوبين
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/orders" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <Package className="sidebar-icon" />
                الطلبات
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/wallets" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <Wallet className="sidebar-icon" />
                المحافظ
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/broadcasts" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <Bell className="sidebar-icon" />
                الإشعارات
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/reports" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <Flag className="sidebar-icon" />
                البلاغات
              </NavLink>
            </li>
            <li className="sidebar-item">
              <NavLink to="/settings" className={({ isActive }) => `sidebar-link ${isActive ? 'active' : ''}`}>
                <Settings className="sidebar-icon" />
                الإعدادات
              </NavLink>
            </li>
          </ul>
        </nav>

        <div style={{ marginTop: 'auto', paddingTop: 24 }}>
          <button
            className="sidebar-link"
            style={{ width: '100%', border: 'none', background: 'transparent', cursor: 'pointer' }}
            onClick={handleLogout}
          >
            <LogOut className="sidebar-icon" />
            تسجيل الخروج
          </button>
        </div>
      </aside>

      {/* Main Content */}
      <main className="main">
        <Routes>
          <Route path="/" element={<Dashboard />} />
          <Route path="/users" element={<UsersPage />} />
          <Route path="/merchants" element={<Merchants />} />
          <Route path="/couriers" element={<Couriers />} />
          <Route path="/orders" element={<Orders />} />
          <Route path="/wallets" element={<Wallets />} />
          <Route path="/broadcasts" element={<Broadcasts />} />
          <Route path="/reports" element={<ComingSoon title="البلاغات" />} />
          <Route path="/settings" element={<ComingSoon title="الإعدادات" />} />
        </Routes>
      </main>
    </div>
  );
}

function ComingSoon({ title }: { title: string }) {
  return (
    <div>
      <div className="header">
        <h1 className="page-title">{title}</h1>
      </div>
      <div className="table-container">
        <div className="empty-state">
          <Settings size={48} color="var(--text-secondary)" />
          <p style={{ marginTop: 16, fontSize: 18 }}>قيد التطوير</p>
        </div>
      </div>
    </div>
  );
}

export default App;
