import { LayoutDashboard, Calendar, Users, UserCog, TrendingUp, Building2, FileText } from 'lucide-react';

interface SidebarProps {
  currentView: 'dashboard' | 'crews';
  setCurrentView: (view: 'dashboard' | 'crews') => void;
}

const menuItems = [
  { icon: LayoutDashboard, label: 'Panel', view: 'dashboard' as const },
  { icon: Calendar, label: 'Planificación', view: null },
  { icon: Users, label: 'Cuadrillas', view: 'crews' as const },
  { icon: UserCog, label: 'Trabajadores', view: null },
  { icon: TrendingUp, label: 'Hitos', view: null },
  { icon: Building2, label: 'Plantas', view: null },
  { icon: FileText, label: 'Reportes', view: null },
];

export function Sidebar({ currentView, setCurrentView }: SidebarProps) {
  return (
    <aside className="w-64 bg-white dark:bg-slate-800 border-r border-gray-200 dark:border-slate-700 flex flex-col transition-colors duration-300">
      {/* Logo */}
      <div className="p-6 border-b border-gray-200 dark:border-slate-700">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 bg-gradient-to-br from-blue-500 to-cyan-400 rounded-lg flex items-center justify-center">
            <Building2 className="w-6 h-6 text-white" />
          </div>
          <div>
            <h1 className="text-gray-900 dark:text-white">Barca Digital</h1>
          </div>
        </div>
      </div>

      {/* Menu Items */}
      <nav className="flex-1 p-4 space-y-1">
        {menuItems.map((item, index) => (
          <button
            key={index}
            onClick={() => item.view && setCurrentView(item.view)}
            disabled={!item.view}
            className={`w-full flex items-center gap-3 px-4 py-3 rounded-lg transition-all duration-200 ${
              item.view === currentView
                ? 'bg-blue-50 dark:bg-blue-900/30 text-blue-600 dark:text-blue-400'
                : item.view
                ? 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-slate-700'
                : 'text-gray-400 dark:text-gray-600 cursor-not-allowed'
            }`}
          >
            <item.icon className="w-5 h-5" />
            <span>{item.label}</span>
          </button>
        ))}
      </nav>
    </aside>
  );
}