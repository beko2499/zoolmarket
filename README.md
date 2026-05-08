<p align="center">
  <img src="zoul_landing/assets/logo.png" alt="Zoul Market Logo" width="150"/>
</p>

<h1 align="center">🛒 Zoul Market — زول ماركت</h1>

<p align="center">
  <strong>منصة تجارة إلكترونية متكاملة مصممة خصيصاً للسوق السوداني</strong><br/>
  A full-stack e-commerce ecosystem built for the Sudanese market
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter" alt="Flutter"/>
  <img src="https://img.shields.io/badge/Node.js-20+-339933?logo=node.js" alt="Node.js"/>
  <img src="https://img.shields.io/badge/MongoDB-7.0-47A248?logo=mongodb" alt="MongoDB"/>
  <img src="https://img.shields.io/badge/React-19-61DAFB?logo=react" alt="React"/>
  <img src="https://img.shields.io/badge/Firebase-FCM-FFCA28?logo=firebase" alt="Firebase"/>
  <img src="https://img.shields.io/badge/Socket.io-Realtime-010101?logo=socket.io" alt="Socket.io"/>
</p>

---

## 📖 نظرة عامة — Overview

**Zoul Market** is a complete e-commerce ecosystem consisting of **5 interconnected components** — a customer mobile app, a courier delivery app, a backend API server, an admin dashboard, and a marketing landing page. The platform connects buyers, merchants, and delivery couriers in a seamless Sudanese marketplace experience with real-time chat, digital wallet payments, QR code verification, and push notifications.

> **الهدف:** بناء منصة تجارة إلكترونية كاملة من الصفر تخدم السوق السوداني — من تطبيق الزبون إلى لوحة تحكم الإدارة — بأحدث التقنيات وتجربة مستخدم سلسة بالعربي.

---

## 🏗️ Architecture — هيكل المشروع

```
zoolmarket/
├── zoul_market/        # 📱 Customer App (Flutter)
├── zoul_courier/       # 🚴 Courier/Delivery App (Flutter)
├── zoul_server/        # ⚙️ Backend API Server (Node.js + Express + MongoDB)
├── zoul_admin/         # 🖥️ Admin Dashboard (React + TypeScript + Vite)
├── zoul_landing/       # 🌐 Landing Page (HTML/CSS/JS)
└── README.md
```

---

## 📱 1. Zoul Market — تطبيق الزبون (`zoul_market/`)

The main customer-facing mobile application built with **Flutter (Dart)**.

### Tech Stack
| Technology | Purpose |
|---|---|
| Flutter 3.10+ | Cross-platform UI framework |
| Provider | State management |
| GoRouter | Declarative routing with role-based guards |
| Firebase (FCM) | Push notifications |
| Google Maps | Delivery location & tracking |
| Socket.io | Real-time chat & order updates |

### Features
- 🔐 **Auth System** — Phone/email OTP login, role selection (User/Merchant), guest browsing
- 🏪 **Merchant Stores** — Browse stores, view products, merchant ratings
- 🛒 **Shopping Cart** — Add/remove items, quantity control, checkout flow
- 💰 **Digital Wallet** — Balance management, transaction history, QR payments
- 📦 **Order Management** — Place orders, real-time status tracking, invoice generation
- 💬 **Real-time Chat** — Negotiation chat (buyer↔merchant), direct messaging
- 🔍 **Search & Favorites** — Product search, save favorites
- 📷 **QR Scanner** — Scan QR codes for payments and order verification
- 🔔 **Push Notifications** — FCM-powered order updates and promotions
- 🌙 **Dark/Light Theme** — Full theme support with persistent preference
- 🌍 **Arabic RTL** — Native right-to-left Arabic interface

### Key Files
```
lib/
├── main.dart                  # App entry point, Firebase init, providers setup
├── app_router.dart            # GoRouter config with role-based access control
├── core/
│   ├── constants/             # App routes, colors, API endpoints
│   ├── providers/             # Theme provider
│   ├── services/              # API service, FCM service
│   ├── theme/                 # Light/dark theme definitions
│   └── utils/                 # Utility functions
├── features/
│   ├── auth/                  # Login, splash, role selection, onboarding
│   ├── user/                  # All customer screens (20+ screens)
│   │   └── screens/
│   │       ├── home/          # Main feed, categories, banners
│   │       ├── cart/          # Shopping cart
│   │       ├── checkout/      # Checkout flow
│   │       ├── wallet/        # Digital wallet
│   │       ├── chat/          # Negotiation & direct chat
│   │       ├── invoice/       # Order invoices
│   │       ├── scanner/       # QR code scanner
│   │       ├── search/        # Product search
│   │       ├── favorites/     # Saved products
│   │       ├── store/         # Merchant store view
│   │       ├── profile/       # User profile
│   │       ├── notifications/ # Notification center
│   │       └── ...
│   └── merchant/              # Merchant-specific screens
│       └── screens/
│           ├── dashboard/     # Sales overview, stats
│           ├── registration/  # Store registration flow
│           ├── product/       # Add/edit products
│           ├── orders/        # Manage incoming orders
│           ├── scanner/       # Merchant QR scanner
│           └── profile/       # Store profile management
└── shared/
    ├── models/                # Data models (User, Product, Order, etc.)
    ├── providers/             # Shared providers (Wallet, Orders)
    └── widgets/               # Reusable UI components
```

---

## 🚴 2. Zoul Courier — تطبيق المندوب (`zoul_courier/`)

Delivery courier application for managing shipments and deliveries.

### Tech Stack
| Technology | Purpose |
|---|---|
| Flutter 3.10+ | Cross-platform UI |
| Provider | State management |
| GoRouter | Navigation |
| Firebase FCM | Push notifications for new orders |
| Geolocator | GPS tracking |
| Lottie | Smooth animations |

### Features
- 🔐 **Courier Registration** — Apply as courier with documents, await admin approval
- 📦 **Order Dashboard** — View available deliveries, accept/reject orders
- 🗺️ **GPS Tracking** — Real-time location for delivery tracking
- 💰 **Earnings Wallet** — Track delivery earnings and payments
- 🔔 **Notifications** — Real-time alerts for new delivery requests
- 👤 **Profile** — Manage courier profile and status

### Key Files
```
lib/
├── main.dart                      # App entry, Firebase, providers
├── core/
│   ├── constants/app_routes.dart  # Route definitions
│   ├── providers/                 # Auth, theme, notification providers
│   ├── services/                  # API, FCM services
│   └── theme/                     # App theme
├── features/
│   ├── auth/                      # Login, splash, pending approval
│   ├── registration/              # Courier registration flow
│   ├── home/                      # Dashboard, profile screens
│   └── notifications/             # Notification center
└── shared/                        # Shared models and widgets
```

---

## ⚙️ 3. Zoul Server — السيرفر (`zoul_server/`)

RESTful API backend powering the entire ecosystem.

### Tech Stack
| Technology | Purpose |
|---|---|
| Node.js 20 | Runtime |
| Express.js | HTTP framework |
| MongoDB + Mongoose | Database & ODM |
| Socket.io | Real-time WebSocket events |
| JWT | Authentication tokens |
| Firebase Admin | Push notifications (FCM) |
| Multer + Sharp | Image upload & processing |
| Telegram Bot API | Admin alerts & OTP delivery |
| WhatsApp Web.js | WhatsApp notifications |

### API Endpoints
| Route | Controller | Description |
|---|---|---|
| `/api/auth` | `authController` | Register, login, OTP, profile |
| `/api/products` | `productController` | CRUD products |
| `/api/orders` | `orderController` | Order lifecycle management |
| `/api/chats` | `chatController` | Real-time messaging |
| `/api/wallet` | `walletController` | Balance, transactions |
| `/api/shipments` | `shipmentController` | Delivery management |
| `/api/admin` | `adminController` | Admin operations |
| `/api/categories` | `categoryController` | Product categories |
| `/api/ratings` | `ratingController` | Merchant ratings |
| `/api/upload` | `uploadController` | Image upload & serve |
| `/api/notifications` | `notificationController` | Push notifications |
| `/api/landing-feedback` | (inline) | Landing page feedback → Telegram |

### Data Models
| Model | Fields |
|---|---|
| `User` | Phone, email, name, role (user/merchant/courier), wallet, FCM token, merchant info |
| `Product` | Name, description, price, images, category, merchant ID, stock |
| `Order` | Items, status flow (pending→paid→pickup→delivering→delivered), delivery info |
| `Chat` | Participants, messages, order reference, timestamps |
| `Shipment` | Order ref, courier assignment, pickup/delivery locations, status |
| `Wallet/Transaction` | Balance, transaction history, type (credit/debit) |
| `Rating` | User, merchant, score, review text |
| `Notification` | Target user, title, body, type, read status |
| `BroadcastNotification` | Mass notifications with scheduling |

### Key Files
```
zoul_server/
├── server.js              # Express app, Socket.io, route mounting, landing feedback
├── config/
│   ├── config.js          # Environment config loader
│   └── db.js              # MongoDB connection
├── controllers/           # Business logic (11 controllers)
├── models/                # Mongoose schemas (12 models)
├── routes/                # Express route definitions (11 route files)
├── middleware/
│   ├── auth.js            # JWT verification middleware
│   └── upload.js          # Multer file upload config
├── services/
│   ├── notificationService.js  # FCM push + scheduled broadcasts
│   ├── telegramBot.js          # Telegram bot for admin alerts
│   ├── emailService.js         # Gmail SMTP for OTP emails
│   └── whatsappBot.js          # WhatsApp integration
├── deploy.sh              # VPS deployment script
├── .env.example           # Environment template
└── package.json           # Dependencies
```

---

## 🖥️ 4. Zoul Admin — لوحة التحكم (`zoul_admin/`)

Web-based administration dashboard for managing the platform.

### Tech Stack
| Technology | Purpose |
|---|---|
| React 19 | UI framework |
| TypeScript | Type safety |
| Vite 7 | Build tool |
| React Router DOM 7 | SPA routing |
| TanStack React Query | Server state management |
| Lucide React | Icon library |

### Dashboard Pages
| Page | Description |
|---|---|
| `Dashboard.tsx` | Overview stats, charts, quick actions |
| `Users.tsx` | Manage all registered users |
| `Merchants.tsx` | Approve/reject merchant applications, manage stores |
| `Couriers.tsx` | Approve/reject courier applications, track activity |
| `Orders.tsx` | View and manage all orders across the platform |
| `Wallets.tsx` | Manage user wallets, process top-ups |
| `Broadcasts.tsx` | Send push notifications to users (immediate or scheduled) |
| `Login.tsx` | Admin authentication |

### Key Files
```
zoul_admin/
├── index.html             # Entry HTML
├── src/
│   ├── main.tsx           # React entry point
│   ├── App.tsx            # Router, sidebar navigation, protected layout
│   ├── index.css          # Global styles & design system
│   ├── App.css            # App-specific styles
│   ├── lib/api.ts         # API client with JWT management
│   ├── types/index.ts     # TypeScript interfaces
│   └── pages/             # 8 page components
├── vite.config.ts         # Vite configuration
├── tsconfig.json          # TypeScript config
└── package.json           # Dependencies
```

---

## 🌐 5. Zoul Landing — صفحة الهبوط (`zoul_landing/`)

Marketing landing page for app promotion and user feedback collection.

### Tech Stack
- Pure **HTML5 / CSS3 / JavaScript** (no framework)
- Responsive design with modern CSS (glassmorphism, gradients, particles)
- Telegram Bot API for feedback delivery

### Features
- 🎨 **Animated Hero** — Floating particles, icon animations, parallax
- 📸 **Screenshots Carousel** — App screenshots showcase
- ⭐ **Star Rating** — Interactive 5-star feedback widget
- 📝 **Feedback Form** — Sends user feedback directly to Telegram
- 📥 **APK Download** — Direct download link with tracking
- 📱 **Fully Responsive** — Mobile-first design

### Key Files
```
zoul_landing/
├── index.html       # Full landing page structure (26KB)
├── style.css        # Animations, gradients, responsive styles (28KB)
├── script.js        # Particles, scroll reveal, feedback form, star rating
└── assets/          # Screenshots, mockups, APK, logo, icons
```

---

## 🔧 Setup & Installation

### Prerequisites
- **Node.js 20+** & npm
- **MongoDB 7+**
- **Flutter SDK 3.10+**
- **Android Studio** / **Xcode** (for mobile builds)

### 1. Backend Server
```bash
cd zoul_server
cp .env.example .env        # Configure your environment
npm install
npm run dev                 # Development with nodemon
```

### 2. Customer App
```bash
cd zoul_market
flutter pub get
flutter run                 # Run on connected device/emulator
```

### 3. Courier App
```bash
cd zoul_courier
flutter pub get
flutter run
```

### 4. Admin Dashboard
```bash
cd zoul_admin
npm install
npm run dev                 # Vite dev server
npm run build               # Production build (served by backend at /admin)
```

### 5. Landing Page
```bash
# Static files — open index.html or serve with any HTTP server
cd zoul_landing
npx serve .
```

---

## 🔄 Real-time Architecture

```
┌─────────────┐     WebSocket      ┌──────────────┐     MongoDB
│  Flutter App │ ←──────────────→   │  Node.js API  │ ←──────────→  Database
│  (Customer)  │     Socket.io      │  + Socket.io  │
└─────────────┘                     └──────┬───────┘
                                           │
┌─────────────┐     WebSocket              │        Firebase FCM
│  Flutter App │ ←─────────────────────────┤  ──────────────→  Push Notifications
│  (Courier)   │                           │
└─────────────┘                            │
                                           │
┌─────────────┐     REST API               │        Telegram Bot
│  React Admin │ ←─────────────────────────┤  ──────────────→  Admin Alerts
│  Dashboard   │                           │
└─────────────┘                            │
                                           │
┌─────────────┐     Telegram API           │
│  Landing     │ ──────────────────────────┘
│  Page        │     (Feedback)
└─────────────┘
```

---

## 🔐 Security

- **JWT Authentication** — Token-based auth with 30-day expiry
- **Role-Based Access Control** — User, Merchant, Courier, Admin roles enforced at both client and server
- **Firestore Security Rules** — Granular read/write permissions per collection
- **Password Hashing** — bcrypt for credential storage
- **Input Validation** — Server-side validation on all endpoints
- **Environment Variables** — Secrets stored in `.env` (not committed)

---

## 🚀 Deployment

The server is designed for **VPS deployment** (Ubuntu 24.04):
- **PM2** for process management
- **MongoDB** as the database
- **Nginx** as reverse proxy (config included)
- Admin dashboard served as static files from the backend
- `deploy.sh` script for automated server setup

---

## 📊 Project Stats

| Component | Language | Files | Description |
|---|---|---|---|
| `zoul_market` | Dart/Flutter | 50+ | Customer mobile app |
| `zoul_courier` | Dart/Flutter | 20+ | Courier delivery app |
| `zoul_server` | JavaScript | 30+ | Backend API server |
| `zoul_admin` | TypeScript/React | 15+ | Admin web dashboard |
| `zoul_landing` | HTML/CSS/JS | 3 | Marketing landing page |

---

## 💭 نظرتي بعد الانتهاء — Post-Project Reflections

هذا المشروع كان رحلة تعلّم حقيقية من الصفر إلى منتج كامل. أهم الدروس:

1. **Full-Stack Thinking** — بناء كل الطبقات (Mobile + API + Admin + Landing) علّمني أفكر في النظام ككل وليس كأجزاء منفصلة.

2. **Real-time is King** — دمج Socket.io مع Flutter للشات والتتبع الحي غيّر تجربة المستخدم بشكل جذري.

3. **Role-Based Architecture** — تصميم نظام الأدوار (زبون/تاجر/مندوب/أدمن) من البداية وفّر وقت كبير في التطوير.

4. **Arabic-First UX** — بناء تطبيق عربي RTL من البداية أسهل بكثير من تعريب تطبيق إنجليزي لاحقاً.

5. **Security Layers** — JWT + Firestore Rules + Role Guards = حماية متعددة الطبقات ضرورية لأي تطبيق تجاري.

6. **DevOps Matters** — سكربتات النشر (`deploy.sh`, `upload.ps1`) وفّرت ساعات من العمل اليدوي المتكرر.

> **الخلاصة:** المشروع ده إثبات إن مطوّر واحد يقدر يبني منظومة تجارة إلكترونية كاملة باستخدام أدوات مفتوحة المصدر وبنية نظيفة. الخطوة الجاية هي إضافة نظام دفع إلكتروني حقيقي وتوسيع التغطية الجغرافية.

---

## 👤 Developer

**Abubkr Abbas** — Full-Stack & Mobile Developer

---

<p align="center">
  <sub>Built with ❤️ for Sudan 🇸🇩</sub>
</p>
