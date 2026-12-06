import type { Metadata, Viewport } from 'next';
import { JetBrains_Mono } from 'next/font/google';
import { Toaster } from 'react-hot-toast';
import { SoundProvider } from '@/components/sound/SoundProvider';
import './globals.css';

const jetbrainsMono = JetBrains_Mono({
  variable: '--font-jetbrains',
  subsets: ['latin'],
  display: 'swap',
});

export const metadata: Metadata = {
  title: 'Nexus',
  description:
    'Liquid-glass capture studio, visual knowledge cupboard, and constellation map for your Second Brain.',
  manifest: '/manifest.webmanifest',
  icons: {
    icon: [{ url: '/favicon.svg', type: 'image/svg+xml' }],
    apple: [{ url: '/icon-192.png' }],
  },
  appleWebApp: {
    capable: true,
    statusBarStyle: 'black-translucent',
    title: 'Nexus',
  },
};

export const viewport: Viewport = {
  themeColor: [
    { media: '(prefers-color-scheme: dark)', color: '#05050a' },
    { media: '(prefers-color-scheme: light)', color: '#f7f6fc' },
  ],
};

// Synchronously restores persisted skin before first paint (zero flash).
const SKIN_BOOT_SCRIPT = `(function(){try{var s=localStorage.getItem('nexus-skin-v2');if(s==='prism'||s==='velvet'||s==='x'||s==='porcelain'){document.documentElement.dataset.skin=s;}}catch(e){}})();`;

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en" data-skin="prism" suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: SKIN_BOOT_SCRIPT }} />
      </head>
      <body
        className={`${jetbrainsMono.variable} bg-void font-sans text-ink antialiased`}
      >
        <SoundProvider />
        {children}
        <Toaster
          position="bottom-center"
          toastOptions={{
            duration: 2800,
            style: {
              background: 'var(--nx-glass)',
              color: 'var(--nx-ink)',
              border: '1px solid var(--nx-line-strong)',
              backdropFilter: 'blur(24px)',
              borderRadius: '14px',
              fontSize: '13px',
              fontFamily: 'var(--font-sans)',
              boxShadow: 'var(--shadow-float)',
            },
            error: {
              iconTheme: { primary: 'var(--nx-danger)', secondary: 'var(--nx-elevated)' },
            },
          }}
        />
      </body>
    </html>
  );
}
