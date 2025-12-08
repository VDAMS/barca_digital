import { useState } from 'react';
import { Toaster } from 'sonner@2.0.3';
import { HRSidebar } from './components/hr/HRSidebar';
import { HRHeader } from './components/hr/HRHeader';
import { HRDashboard } from './components/hr/HRDashboard';
import { EmployeeDirectory } from './components/hr/EmployeeDirectory';
import { TimeTracking } from './components/hr/TimeTracking';
import { VacationsLeave } from './components/hr/VacationsLeave';
import { Documents } from './components/hr/Documents';
import { Organigram } from './components/hr/Organigram';
import { Payroll } from './components/hr/Payroll';
import { Performance } from './components/hr/Performance';
import { Onboarding } from './components/hr/Onboarding';
import { Reports } from './components/hr/Reports';
import { CrewPlanning } from './components/hr/CrewPlanning';
import { ReplacementEngine } from './components/hr/ReplacementEngine';
import MonthlyPlanningEnhanced from './components/hr/MonthlyPlanningEnhanced';
import { NotificationCenter } from './components/hr/NotificationCenter';
import { BillingReports } from './components/hr/BillingReports';

export type ViewType = 'dashboard' | 'employees' | 'time' | 'vacations' | 'documents' | 'organigram' | 'payroll' | 'performance' | 'onboarding' | 'reports' | 'crews' | 'replacements' | 'monthly-planning' | 'notifications' | 'billing';

export default function App() {
  const [isDarkMode, setIsDarkMode] = useState(true);
  const [currentView, setCurrentView] = useState<ViewType>('dashboard');
  const [isSidebarCollapsed, setIsSidebarCollapsed] = useState(false);

  const toggleTheme = () => {
    setIsDarkMode(!isDarkMode);
  };

  const toggleSidebar = () => {
    setIsSidebarCollapsed(!isSidebarCollapsed);
  };

  const renderView = () => {
    switch (currentView) {
      case 'dashboard':
        return <HRDashboard />;
      case 'employees':
        return <EmployeeDirectory />;
      case 'time':
        return <TimeTracking />;
      case 'vacations':
        return <VacationsLeave />;
      case 'documents':
        return <Documents />;
      case 'organigram':
        return <Organigram />;
      case 'payroll':
        return <Payroll />;
      case 'performance':
        return <Performance />;
      case 'onboarding':
        return <Onboarding />;
      case 'reports':
        return <Reports />;
      case 'crews':
        return <CrewPlanning />;
      case 'replacements':
        return <ReplacementEngine />;
      case 'monthly-planning':
        return <MonthlyPlanningEnhanced />;
      case 'notifications':
        return <NotificationCenter />;
      case 'billing':
        return <BillingReports />;
      default:
        return <HRDashboard />;
    }
  };

  return (
    <div className={`${isDarkMode ? 'dark' : ''}`}>
      <Toaster position="top-right" richColors theme={isDarkMode ? 'dark' : 'light'} />
      <div className="flex h-screen bg-gray-50 dark:bg-slate-900 transition-colors duration-300">
        {!isSidebarCollapsed && (
          <HRSidebar currentView={currentView} setCurrentView={setCurrentView} />
        )}
        
        <main className="flex-1 overflow-auto">
          <HRHeader 
            isDarkMode={isDarkMode} 
            toggleTheme={toggleTheme}
            isSidebarCollapsed={isSidebarCollapsed}
            toggleSidebar={toggleSidebar}
          />
          
          <div className={currentView === 'monthly-planning' ? '' : 'p-4 sm:p-6 max-w-[1280px] mx-auto'}>
            {renderView()}
          </div>
        </main>
      </div>
    </div>
  );
}