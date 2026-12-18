import type {ReactNode} from 'react';
import Sidebar from './Sidebar.tsx';
import Topbar from './Topbar.tsx';

type AppLayoutProps = {
    children: ReactNode
}


function AppLayout({children}: AppLayoutProps) {
    return (

        <div>
            <Sidebar/>
            <main>
                <Topbar/>
                <section>{children}</section>
            </main>
        </div>)
}

export default AppLayout;
