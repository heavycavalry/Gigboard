import {CalendarDays, ClipboardList, FolderOpen, Guitar, LayoutDashboard, Ticket} from 'lucide-react';
import {NavLink} from 'react-router-dom';


const navigationItems = [
    {label: 'Dashboard', path: '/', icon: LayoutDashboard, end: true},
    {label: 'Próby', path: '/rehershals', icon: Guitar},
    {label: 'Kalendarz', path: '/calendar', icon: CalendarDays},
    {label: 'Festiwale i koncerty', path: '/festivals', icon: Ticket},
    {label: 'Zadania', path: '/tasks', icon: ClipboardList},
    {label: 'Materiały', path: '/materials', icon: FolderOpen},
]

function Navigation() {
    return (
        <nav className="navigation">
            {navigationItems.map((item) => {
                const Icon = item.icon;
                return (
                    <NavLink
                        key={item.path}
                        className={({isActive}) => isActive ? `navigation-link active` : 'navigation-link'}
                        to={item.path}
                        end={item.end}>
                        <Icon/>
                        {item.label}
                    </NavLink>)
            })}
        </nav>
    )
}

export default Navigation
