// Admin API helper — replaces Firebase

const API_BASE = '/api'; // Uses relative URL (served from same server)

function getToken(): string | null {
    return localStorage.getItem('admin_token');
}

export function setToken(token: string) {
    localStorage.setItem('admin_token', token);
}

export function clearToken() {
    localStorage.removeItem('admin_token');
}

export function isLoggedIn(): boolean {
    return !!getToken();
}

async function request(method: string, endpoint: string, body?: any) {
    const headers: Record<string, string> = {
        'Content-Type': 'application/json',
    };
    const token = getToken();
    if (token) {
        headers['Authorization'] = `Bearer ${token}`;
    }

    const res = await fetch(`${API_BASE}${endpoint}`, {
        method,
        headers,
        body: body ? JSON.stringify(body) : undefined,
    });

    if (res.status === 401) {
        clearToken();
        window.location.href = '/admin/login';
        throw new Error('Unauthorized');
    }

    return res.json();
}

export const api = {
    get: (endpoint: string) => request('GET', endpoint),
    post: (endpoint: string, body?: any) => request('POST', endpoint, body),
    put: (endpoint: string, body?: any) => request('PUT', endpoint, body),
    del: (endpoint: string) => request('DELETE', endpoint),
};
