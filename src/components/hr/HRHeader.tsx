import { useState } from 'react';
import { Search, Bell, Sun, Moon, Settings, HelpCircle, Menu, PanelLeftClose, PanelLeft, Clock, Calendar, AlertCircle } from 'lucide-react';

interface HRHeaderProps {
  isDarkMode: boolean;
  toggleTheme: () => void;
  isSidebarCollapsed?: boolean;
  toggleSidebar?: () => void;
}

interface QuickNotification {
  id: string;
  type: 'info' | 'warning' | 'success';
  message: string;
  time: string;
}

const quickNotifications: QuickNotification[] = [
  { id: '1', type: 'warning', message: 'Carlos Muñoz debe confirmar turno del 05/12', time: 'Hace 30min' },
  { id: '2', type: 'info', message: 'Nuevo turno asignado en Arauco Valdivia', time: 'Hace 2h' },
  { id: '3', type: 'success', message: 'Reemplazo encontrado para Juan Pérez', time: 'Hace 6h' },
];

export function HRHeader({ isDarkMode, toggleTheme, isSidebarCollapsed, toggleSidebar }: HRHeaderProps) {
  const [showNotifications, setShowNotifications] = useState(false);
  const currentDate = new Date().toLocaleDateString('es-ES', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric'
  });

  return (
    <header className="bg-white dark:bg-slate-800 border-b border-gray-200 dark:border-slate-700 transition-colors duration-300 shadow-barca-1 sticky top-0 z-40">
      <div className="px-4 sm:px-6 py-4">
        <div className="flex items-center justify-between gap-4">
          {/* Sidebar Toggle Button */}
          {toggleSidebar && (
            <button 
              onClick={toggleSidebar}
              className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors"
              title={isSidebarCollapsed ? 'Mostrar menú' : 'Ocultar menú'}
            >
              {isSidebarCollapsed ? (
                <PanelLeft className="w-5 h-5 text-gray-600 dark:text-gray-400" />
              ) : (
                <PanelLeftClose className="w-5 h-5 text-gray-600 dark:text-gray-400" />
              )}
            </button>
          )}

          {/* Search */}
          <div className="flex-1 max-w-xl">
            <div className="relative">
              <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-5 h-5 text-gray-400" />
              <input
                type="text"
                placeholder="Buscar empleados, cuadrillas, servicios..."
                className="w-full pl-10 pr-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-input text-gray-900 dark:text-white placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent transition-all"
              />
            </div>
          </div>
          
          <div className="flex items-center gap-2">
            {/* Date */}
            <div className="hidden xl:block text-sm text-gray-600 dark:text-gray-400 mr-2">
              {currentDate}
            </div>

            {/* Help */}
            <button className="hidden md:block p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors">
              <HelpCircle className="w-5 h-5 text-gray-600 dark:text-gray-400" />
            </button>
            
            {/* Theme Toggle */}
            <button
              onClick={toggleTheme}
              className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors"
            >
              {isDarkMode ? (
                <Sun className="w-5 h-5 text-gray-600 dark:text-gray-400" />
              ) : (
                <Moon className="w-5 h-5 text-gray-600 dark:text-gray-400" />
              )}
            </button>
            
            {/* Notifications */}
            <div className="relative">
              <button 
                onClick={() => setShowNotifications(!showNotifications)}
                className="relative p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors"
              >
                <Bell className="w-5 h-5 text-gray-600 dark:text-gray-400" />
                <span className="absolute top-1 right-1 w-2 h-2 bg-red-500 rounded-full animate-pulse"></span>
              </button>

              {/* Dropdown de notificaciones */}
              {showNotifications && (
                <>
                  <div 
                    className="fixed inset-0 z-40" 
                    onClick={() => setShowNotifications(false)}
                  ></div>
                  <div className="absolute right-0 mt-2 w-80 bg-white dark:bg-slate-800 rounded-xl shadow-lg border border-gray-200 dark:border-slate-700 z-50">
                    <div className="p-4 border-b border-gray-200 dark:border-slate-700">
                      <div className="flex items-center justify-between">
                        <h3 className="text-gray-900 dark:text-white">Notificaciones</h3>
                        <span className="px-2 py-1 bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400 rounded-full text-xs">
                          {quickNotifications.length} nuevas
                        </span>
                      </div>
                    </div>
                    <div className="max-h-96 overflow-y-auto">
                      {quickNotifications.map((notif) => (
                        <div 
                          key={notif.id}
                          className="p-4 border-b border-gray-200 dark:border-slate-700 hover:bg-gray-50 dark:hover:bg-slate-700 transition-colors cursor-pointer"
                        >
                          <div className="flex items-start gap-3">
                            <div className={`w-8 h-8 rounded-lg flex items-center justify-center flex-shrink-0 ${
                              notif.type === 'warning' ? 'bg-yellow-100 dark:bg-yellow-900/30' :
                              notif.type === 'success' ? 'bg-green-100 dark:bg-green-900/30' :
                              'bg-[#2563EB]/10 dark:bg-[#2563EB]/20'
                            }`}>
                              {notif.type === 'warning' && <AlertCircle className="w-4 h-4 text-yellow-600 dark:text-yellow-400" />}
                              {notif.type === 'success' && <Calendar className="w-4 h-4 text-green-600 dark:text-green-400" />}
                              {notif.type === 'info' && <Bell className="w-4 h-4 text-[#2563EB] dark:text-[#3B82F6]" />}
                            </div>
                            <div className="flex-1 min-w-0">
                              <p className="text-sm text-gray-900 dark:text-white mb-1">
                                {notif.message}
                              </p>
                              <p className="text-xs text-gray-500 dark:text-gray-400">
                                {notif.time}
                              </p>
                            </div>
                          </div>
                        </div>
                      ))}
                    </div>
                    <div className="p-3 border-t border-gray-200 dark:border-slate-700">
                      <button className="w-full text-center text-sm text-[#2563EB] dark:text-[#3B82F6] hover:underline">
                        Ver todas las notificaciones
                      </button>
                    </div>
                  </div>
                </>
              )}
            </div>

            {/* Settings */}
            <button className="hidden md:block p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors">
              <Settings className="w-5 h-5 text-gray-600 dark:text-gray-400" />
            </button>
            
            {/* User Avatar */}
            <button className="flex items-center gap-3 pl-3 pr-2 md:pr-4 py-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors">
              <div className="w-10 h-10 bg-gradient-to-br from-[#2563EB] to-[#14B8A6] rounded-full flex items-center justify-center text-white flex-shrink-0">
                AM
              </div>
              <div className="hidden lg:block text-left">
                <p className="text-sm text-gray-900 dark:text-white">Admin User</p>
                <p className="text-xs text-gray-500 dark:text-gray-400">Administrador</p>
              </div>
            </button>
          </div>
        </div>
      </div>
    </header>
  );
}