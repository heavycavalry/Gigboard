import type {ReactNode} from 'react';
import Sidebar from './Sidebar.tsx';
import Topbar from './Topbar.tsx';

type AppLayoutProps = {
    children: ReactNode
}

function AppLayout({children}: AppLayoutProps) {
    return (
        <div className="app-layout">
            <Sidebar/>
            <main className="main-area">
                <Topbar/>
                <section className="main-content">
                    {children}
                </section>
            </main>
        </div>)
}

export default AppLayout;
