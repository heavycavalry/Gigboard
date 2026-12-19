import Navigation from './Navigation.tsx';
import logo from '../../assets/logo.png'

function Sidebar() {
    return (
        <aside className="sidebar">
            <div className="sidebar-brand">
                <img src={logo} className="logo" alt="gigboard"/>
            </div>
            <div className="sidebar-navigation">
                <Navigation/>
            </div>
            <div className="sidebar-footer">
            </div>
        </aside>
    )
}

export default Sidebar
