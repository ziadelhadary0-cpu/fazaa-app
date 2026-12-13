import { useState, useEffect } from 'react';
import axios from 'axios';
import './App.css';

function App() {
  const [isLoggedIn, setIsLoggedIn] = useState(false);
  const [phone, setPhone] = useState('');
  const [password, setPassword] = useState('');
  const [loginError, setLoginError] = useState('');

  const [activeTab, setActiveTab] = useState<'dashboard' | 'orders' | 'drivers' | 'services'>('dashboard');
  const [orders, setOrders] = useState<any[]>([]);
  const [drivers, setDrivers] = useState<any[]>([]);
  const [services, setServices] = useState<any[]>([]);
  const [loading, setLoading] = useState(false);
  const [errorMsg, setErrorMsg] = useState('');
  const [editPrices, setEditPrices] = useState<{ [key: string]: { base: string, perKm: string } }>({});

  // أول ما الصفحة تفتح، بنشوف هل فيه توكن محفوظ ولا لأ
  useEffect(() => {
    const token = localStorage.getItem('adminToken');
    if (token) {
      setIsLoggedIn(true);
      fetchData(token);
    }
  }, []);

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoginError('');
    try {
      const res = await axios.post('http://localhost:3000/auth/login', { phone, password });
      
      if (res.data.user.role !== 'ADMIN') {
        setLoginError('Access denied. You are not an admin.');
        return;
      }

      localStorage.setItem('adminToken', res.data.access_token);
      setIsLoggedIn(true);
      fetchData(res.data.access_token);
    } catch (err) {
      setLoginError('Invalid phone or password');
    }
  };

  const handleLogout = () => {
    localStorage.removeItem('adminToken');
    setIsLoggedIn(false);
  };

  const fetchData = async (token: string) => {
    setLoading(true);
    setErrorMsg('');
    try {
      const config = { headers: { Authorization: `Bearer ${token}` } };

      const ordersRes = await axios.get('http://localhost:3000/orders/admin/all', config);
      setOrders(ordersRes.data);

      const driversRes = await axios.get('http://localhost:3000/providers/all', config);
      setDrivers(driversRes.data);

      const servicesRes = await axios.get('http://localhost:3000/services');
      setServices(servicesRes.data);

      const initialPrices: any = {};
      servicesRes.data.forEach((s: any) => {
        initialPrices[s.id] = { base: s.basePrice.toString(), perKm: s.pricePerKm.toString() };
      });
      setEditPrices(initialPrices);

      setLoading(false);
    } catch (error) {
      setErrorMsg("Error fetching data. Token might be expired.");
      setLoading(false);
    }
  };

  const handleUpdatePrice = async (serviceId: string) => {
    try {
      const token = localStorage.getItem('adminToken');
      const config = { headers: { Authorization: `Bearer ${token}` } };

      await axios.patch(`http://localhost:3000/services/${serviceId}`, {
        basePrice: Number(editPrices[serviceId].base),
        pricePerKm: Number(editPrices[serviceId].perKm),
      }, config);

      alert('Service updated successfully!');
      fetchData(token!);
    } catch (error) {
      alert('Failed to update service');
    }
  };

  const getStatusColor = (status: string) => {
    if (status === 'COMPLETED') return '#d1fae5';
    if (status === 'ACCEPTED') return '#dbeafe';
    if (status === 'CANCELLED') return '#fee2e2';
    return '#fef3c7';
  };

  const getStatusTextColor = (status: string) => {
    if (status === 'COMPLETED') return '#065f46';
    if (status === 'ACCEPTED') return '#1e40af';
    if (status === 'CANCELLED') return '#991b1b';
    return '#92400e';
  };

  const totalOrders = orders.length;
  const totalRevenue = orders.reduce((sum, order) => sum + (Number(order.totalPrice) || 0), 0);
  const totalCompanyProfit = orders.reduce((sum, order) => sum + (Number(order.commissionAmount) || 0), 0);

  // شاشة تسجيل الدخول
  if (!isLoggedIn) {
    return (
      <div style={{ display: 'flex', height: '100vh', justifyContent: 'center', alignItems: 'center', backgroundColor: '#0a192f', fontFamily: 'sans-serif' }}>
        <form onSubmit={handleLogin} style={{ backgroundColor: '#172a45', padding: '40px', borderRadius: '15px', display: 'flex', flexDirection: 'column', width: '300px', boxShadow: '0 4px 15px rgba(0,0,0,0.5)' }}>
          <h2 style={{ color: '#64ffda', textAlign: 'center', marginBottom: '30px' }}>FAZAA Admin</h2>
          
          {loginError && <p style={{ color: 'red', fontSize: '0.9rem', textAlign: 'center' }}>{loginError}</p>}
          
          <input 
            type="text" 
            placeholder="Phone Number" 
            value={phone}
            onChange={(e) => setPhone(e.target.value)}
            style={{ padding: '12px', marginBottom: '15px', borderRadius: '8px', border: 'none', backgroundColor: '#0a192f', color: 'white' }}
          />
          <input 
            type="password" 
            placeholder="Password" 
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            style={{ padding: '12px', marginBottom: '20px', borderRadius: '8px', border: 'none', backgroundColor: '#0a192f', color: 'white' }}
          />
          <button type="submit" style={{ padding: '12px', backgroundColor: '#64ffda', color: '#0a192f', border: 'none', borderRadius: '8px', fontWeight: 'bold', cursor: 'pointer', fontSize: '1rem' }}>
            Login
          </button>
        </form>
      </div>
    );
  }

  // لوحة التحكم (لو مسجل دخول)
  return (
    <div style={{ display: 'flex', height: '100vh', fontFamily: 'sans-serif', margin: 0 }}>
      <div style={{ width: '250px', backgroundColor: '#0a192f', color: 'white', padding: '20px' }}>
        <h2 style={{ color: '#64ffda', marginBottom: '40px' }}>FAZAA Admin</h2>
        <ul style={{ listStyleType: 'none', padding: 0 }}>
          <li onClick={() => setActiveTab('dashboard')} style={{ padding: '15px 0', borderBottom: '1px solid #172a45', cursor: 'pointer', fontWeight: activeTab === 'dashboard' ? 'bold' : 'normal', color: activeTab === 'dashboard' ? '#64ffda' : 'white' }}>Dashboard</li>
          <li onClick={() => setActiveTab('orders')} style={{ padding: '15px 0', borderBottom: '1px solid #172a45', cursor: 'pointer', fontWeight: activeTab === 'orders' ? 'bold' : 'normal', color: activeTab === 'orders' ? '#64ffda' : 'white' }}>Orders</li>
          <li onClick={() => setActiveTab('drivers')} style={{ padding: '15px 0', borderBottom: '1px solid #172a45', cursor: 'pointer', fontWeight: activeTab === 'drivers' ? 'bold' : 'normal', color: activeTab === 'drivers' ? '#64ffda' : 'white' }}>Drivers</li>
          <li onClick={() => setActiveTab('services')} style={{ padding: '15px 0', borderBottom: '1px solid #172a45', cursor: 'pointer', fontWeight: activeTab === 'services' ? 'bold' : 'normal', color: activeTab === 'services' ? '#64ffda' : 'white' }}>Services & Prices</li>
        </ul>
        <button onClick={handleLogout} style={{ marginTop: '50px', padding: '10px', width: '100%', backgroundColor: '#ff4d4f', color: 'white', border: 'none', borderRadius: '5px', cursor: 'pointer' }}>
          Logout
        </button>
      </div>

      <div style={{ flex: 1, padding: '40px', backgroundColor: '#f4f6f8', overflowY: 'auto' }}>
        {errorMsg && <p style={{ color: 'red', fontWeight: 'bold' }}>{errorMsg}</p>}
        
        {loading ? (
          <p>Loading data...</p>
        ) : (
          <>
            {activeTab === 'dashboard' && (
              <>
                <h1 style={{ color: '#0a192f', marginTop: 0 }}>Platform Overview</h1>
                <div style={{ display: 'flex', gap: '20px', marginTop: '30px', flexWrap: 'wrap' }}>
                  <div style={{ backgroundColor: 'white', padding: '30px', borderRadius: '12px', boxShadow: '0 4px 6px rgba(0,0,0,0.05)', flex: '1', minWidth: '200px', borderTop: '5px solid #3b82f6' }}>
                    <h3 style={{ margin: 0, color: '#6b7280', fontSize: '1rem' }}>Total Orders</h3>
                    <p style={{ fontSize: '2.5rem', fontWeight: 'bold', margin: '10px 0 0 0', color: '#0a192f' }}>{totalOrders}</p>
                  </div>
                  <div style={{ backgroundColor: 'white', padding: '30px', borderRadius: '12px', boxShadow: '0 4px 6px rgba(0,0,0,0.05)', flex: '1', minWidth: '200px', borderTop: '5px solid #10b981' }}>
                    <h3 style={{ margin: 0, color: '#6b7280', fontSize: '1rem' }}>Total Revenue</h3>
                    <p style={{ fontSize: '2.5rem', fontWeight: 'bold', margin: '10px 0 0 0', color: '#0a192f' }}>QAR {totalRevenue.toFixed(2)}</p>
                  </div>
                  <div style={{ backgroundColor: 'white', padding: '30px', borderRadius: '12px', boxShadow: '0 4px 6px rgba(0,0,0,0.05)', flex: '1', minWidth: '200px', borderTop: '5px solid #f59e0b' }}>
                    <h3 style={{ margin: 0, color: '#6b7280', fontSize: '1rem' }}>Company Profit</h3>
                    <p style={{ fontSize: '2.5rem', fontWeight: 'bold', margin: '10px 0 0 0', color: '#0a192f' }}>QAR {totalCompanyProfit.toFixed(2)}</p>
                  </div>
                </div>
              </>
            )}

            {activeTab === 'orders' && (
              <>
                <h1 style={{ color: '#0a192f', marginTop: 0 }}>All Orders</h1>
                <div style={{ display: 'flex', flexDirection: 'column', gap: '15px', marginTop: '20px' }}>
                  {orders.map((order) => (
                    <div key={order.id} style={{ backgroundColor: 'white', padding: '20px', borderRadius: '8px', boxShadow: '0 2px 4px rgba(0,0,0,0.1)', display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
                      <div>
                        <h3 style={{ margin: 0, color: '#0a192f' }}>{order.service?.name || 'Unknown Service'}</h3>
                        <p style={{ margin: '5px 0', color: '#555', fontSize: '0.9rem' }}>Customer: <strong>{order.customer?.name}</strong> ({order.customer?.phone})</p>
                        <p style={{ margin: '5px 0', color: '#888', fontSize: '0.8rem' }}>Distance: {order.distanceKm?.toFixed(2) || 0} KM</p>
                        {order.rating && (
                          <div style={{ marginTop: '10px', padding: '10px', backgroundColor: '#fffbeb', borderRadius: '5px', border: '1px solid #fcd34d' }}>
                            <p style={{ margin: 0, color: '#d97706', fontWeight: 'bold' }}>⭐ Rating: {order.rating}/5</p>
                            {order.review && <p style={{ margin: '5px 0 0 0', color: '#92400e', fontStyle: 'italic', fontSize: '0.85rem' }}>"{order.review}"</p>}
                          </div>
                        )}
                      </div>
                      <div style={{ textAlign: 'right' }}>
                        <span style={{ backgroundColor: getStatusColor(order.status), color: getStatusTextColor(order.status), padding: '5px 10px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: 'bold' }}>{order.status}</span>
                        <p style={{ margin: '10px 0 5px 0', fontWeight: 'bold', color: '#0a192f' }}>Total: QAR {order.totalPrice ? Number(order.totalPrice).toFixed(2) : '0.00'}</p>
                        <p style={{ margin: '0', color: '#10b981', fontSize: '0.85rem', fontWeight: 'bold' }}>Company Fee: QAR {order.commissionAmount ? Number(order.commissionAmount).toFixed(2) : '0.00'}</p>
                      </div>
                    </div>
                  ))}
                </div>
              </>
            )}

            {activeTab === 'drivers' && (
              <>
                <h1 style={{ color: '#0a192f', marginTop: 0 }}>Registered Drivers</h1>
                <div style={{ display: 'flex', flexDirection: 'column', gap: '15px', marginTop: '20px' }}>
                  {drivers.map((driver) => (
                    <div key={driver.id} style={{ backgroundColor: 'white', padding: '20px', borderRadius: '8px', boxShadow: '0 2px 4px rgba(0,0,0,0.1)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <div>
                        <h3 style={{ margin: 0, color: '#0a192f' }}>{driver.user?.name || 'Unknown Driver'}</h3>
                        <p style={{ margin: '5px 0', color: '#555', fontSize: '0.9rem' }}>Phone: {driver.user?.phone}</p>
                        <p style={{ margin: '5px 0', color: '#888', fontSize: '0.8rem' }}>Vehicle: {driver.vehicleType}</p>
                      </div>
                      <div style={{ textAlign: 'right' }}>
                        <span style={{ backgroundColor: driver.isOnline ? '#d1fae5' : '#f3f4f6', color: driver.isOnline ? '#065f46' : '#374151', padding: '5px 10px', borderRadius: '20px', fontSize: '0.85rem', fontWeight: 'bold' }}>{driver.isOnline ? 'ONLINE' : 'OFFLINE'}</span>
                      </div>
                    </div>
                  ))}
                </div>
              </>
            )}

            {activeTab === 'services' && (
              <>
                <h1 style={{ color: '#0a192f', marginTop: 0 }}>Manage Services & Pricing</h1>
                <div style={{ display: 'flex', flexDirection: 'column', gap: '15px', marginTop: '20px' }}>
                  {services.map((service) => (
                    <div key={service.id} style={{ backgroundColor: 'white', padding: '20px', borderRadius: '8px', boxShadow: '0 2px 4px rgba(0,0,0,0.1)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <div style={{ flex: 1 }}>
                        <h3 style={{ margin: 0, color: '#0a192f' }}>{service.name}</h3>
                        <p style={{ margin: '5px 0', color: '#888', fontSize: '0.8rem' }}>Code: {service.code}</p>
                      </div>
                      
                      <div style={{ display: 'flex', gap: '15px', alignItems: 'center' }}>
                        <div>
                          <label style={{ display: 'block', fontSize: '0.8rem', color: '#555' }}>Base Price (QAR)</label>
                          <input type="number" value={editPrices[service.id]?.base || ''} onChange={(e) => setEditPrices({...editPrices, [service.id]: {...editPrices[service.id], base: e.target.value}})} style={{ padding: '8px', borderRadius: '5px', border: '1px solid #ccc', width: '80px' }} />
                        </div>
                        <div>
                          <label style={{ display: 'block', fontSize: '0.8rem', color: '#555' }}>Price / KM (QAR)</label>
                          <input type="number" value={editPrices[service.id]?.perKm || ''} onChange={(e) => setEditPrices({...editPrices, [service.id]: {...editPrices[service.id], perKm: e.target.value}})} style={{ padding: '8px', borderRadius: '5px', border: '1px solid #ccc', width: '80px' }} />
                        </div>
                        <button onClick={() => handleUpdatePrice(service.id)} style={{ marginTop: '18px', padding: '8px 15px', backgroundColor: '#0a192f', color: 'white', border: 'none', borderRadius: '5px', cursor: 'pointer' }}>Save</button>
                      </div>
                    </div>
                  ))}
                </div>
              </>
            )}
          </>
        )}
      </div>
    </div>
  );
}

export default App;