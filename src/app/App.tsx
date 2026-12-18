import {Navigate, Route, Routes} from 'react-router-dom';
import '../styles/App.css';
import LoginPage from '../pages/LoginPage.tsx';
import RegisterPage from '../pages/RegisterPage.tsx';
import NotFoundPage from '../pages/NotFoundPage.tsx';
import AppLayout from '../components/layout/AppLayout.tsx';

function App() {
    return (
        <AppLayout>
            <Routes>
                <Route path={'/'} element={<Navigate to={'/login'}/>}/>
                <Route path={'/login'} Component={LoginPage}/>
                <Route path={'/register'} Component={RegisterPage}/>
                <Route path={'*'} Component={NotFoundPage}/>
            </Routes>
        </AppLayout>
    );
}

export default App;
