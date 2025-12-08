import { useState } from 'react';
import { LayoutDashboard, Users, Clock, Calendar, FileText, GitBranch, DollarSign, Target, ClipboardList, BarChart3, UsersRound, Zap, CalendarDays, ChevronDown, ChevronRight, Briefcase, FolderOpen, Bell } from 'lucide-react';
import { ViewType } from '/App';
import barcaLogo from 'figma:asset/64c6e473f9f88e921690125674d11015c3e7e78c.png';

interface HRSidebarProps {
  currentView: ViewType;
  setCurrentView: (view: ViewType) => void;
}

interface MenuItem {
  icon: any;
  label: string;
  view?: ViewType;
  children?: MenuItem[];
}

const menuStructure: MenuItem[] = [
  { 
    icon: LayoutDashboard, 
    label: 'Dashboard', 
    view: 'dashboard' as ViewType 
  },
  {
    icon: Bell,
    label: 'Notificaciones',
    view: 'notifications' as ViewType
  },
  {
    icon: Users,
    label: 'Personal',
    children: [
      { icon: Users, label: 'Empleados', view: 'employees' as ViewType },
      { icon: GitBranch, label: 'Organigrama', view: 'organigram' as ViewType },
      { icon: ClipboardList, label: 'Onboarding', view: 'onboarding' as ViewType },
    ]
  },
  {
    icon: CalendarDays,
    label: 'Planificación',
    children: [
      { icon: CalendarDays, label: 'Vista Mensual', view: 'monthly-planning' as ViewType },
      { icon: UsersRound, label: 'Cuadrillas', view: 'crews' as ViewType },
      { icon: Zap, label: 'Reemplazos', view: 'replacements' as ViewType },
    ]
  },
  {
    icon: Clock,
    label: 'Tiempo',
    children: [
      { icon: Clock, label: 'Asistencia', view: 'time' as ViewType },
      { icon: Calendar, label: 'Vacaciones', view: 'vacations' as ViewType },
    ]
  },
  {
    icon: DollarSign,
    label: 'Finanzas',
    children: [
      { icon: DollarSign, label: 'Nóminas', view: 'payroll' as ViewType },
      { icon: Target, label: 'Evaluaciones', view: 'performance' as ViewType },
    ]
  },
  {
    icon: FolderOpen,
    label: 'Documentos',
    children: [
      { icon: FileText, label: 'Archivos', view: 'documents' as ViewType },
      { icon: BarChart3, label: 'Informes', view: 'reports' as ViewType },
      { icon: DollarSign, label: 'Facturación', view: 'billing' as ViewType },
    ]
  },
];

export function HRSidebar({ currentView, setCurrentView }: HRSidebarProps) {
  // State para controlar qué submenús están expandidos
  const [expandedMenus, setExpandedMenus] = useState<string[]>(['Planificación']); // Planificación expandido por defecto

  const toggleMenu = (label: string) => {
    setExpandedMenus(prev => 
      prev.includes(label) 
        ? prev.filter(item => item !== label)
        : [...prev, label]
    );
  };

  // Función para verificar si una vista está dentro de un grupo
  const isGroupActive = (children?: MenuItem[]) => {
    if (!children) return false;
    return children.some(child => child.view === currentView);
  };

  // Auto-expandir el menú que contiene la vista actual
  const autoExpandCurrentMenu = () => {
    menuStructure.forEach(menu => {
      if (menu.children && isGroupActive(menu.children) && !expandedMenus.includes(menu.label)) {
        setExpandedMenus(prev => [...prev, menu.label]);
      }
    });
  };

  // Ejecutar al cambiar de vista
  useState(() => {
    autoExpandCurrentMenu();
  });

  return (
    <aside className="w-64 lg:w-64 md:w-20 bg-white dark:bg-slate-800 border-r border-gray-200 dark:border-slate-700 flex flex-col transition-all duration-300">
      {/* Logo */}
      <div className="p-6 border-b border-gray-200 dark:border-slate-700">
        <div className="flex items-center gap-3">
          <div className="w-12 h-12 flex items-center justify-center rounded-card overflow-hidden bg-white flex-shrink-0">
            <img src={barcaLogo} alt="BarcaDigital" className="w-full h-full object-contain" />
          </div>
          <div className="hidden lg:block">
            <h1 className="text-gray-900 dark:text-white">BarcaDigital</h1>
            <p className="text-xs text-gray-500 dark:text-gray-400">Barca Servicios SpA</p>
          </div>
        </div>
      </div>

      {/* Menu Items */}
      <nav className="flex-1 p-4 space-y-1 overflow-y-auto">
        {menuStructure.map((item, index) => {
          const isExpanded = expandedMenus.includes(item.label);
          const hasChildren = item.children && item.children.length > 0;
          const isActive = item.view === currentView;
          const isGroupActiveState = isGroupActive(item.children);

          return (
            <div key={index}>
              {/* Menú principal o con hijos */}
              {hasChildren ? (
                <>
                  {/* Botón de grupo expandible */}
                  <button
                    onClick={() => toggleMenu(item.label)}
                    className={`w-full flex items-center justify-between gap-3 px-4 py-3 rounded-button transition-all duration-200 ${
                      isGroupActiveState
                        ? 'bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6]'
                        : 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-slate-700'
                    }`}
                  >
                    <div className="flex items-center gap-3">
                      <item.icon className="w-5 h-5 flex-shrink-0" />
                      <span className="hidden lg:inline">{item.label}</span>
                    </div>
                    <div className="hidden lg:block">
                      {isExpanded ? (
                        <ChevronDown className="w-4 h-4" />
                      ) : (
                        <ChevronRight className="w-4 h-4" />
                      )}
                    </div>
                  </button>

                  {/* Submenú expandible */}
                  {isExpanded && (
                    <div className="ml-4 mt-1 space-y-1 border-l-2 border-gray-200 dark:border-slate-700 pl-2">
                      {item.children!.map((child, childIndex) => (
                        <button
                          key={childIndex}
                          onClick={() => {
                            if (child.view) setCurrentView(child.view);
                          }}
                          className={`w-full flex items-center gap-3 px-3 py-2 rounded-button transition-all duration-200 relative ${
                            child.view === currentView
                              ? 'bg-gradient-to-r from-[#14B8A6]/20 to-[#2563EB]/20 text-[#14B8A6] dark:text-[#14B8A6] shadow-barca-1'
                              : 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-slate-700'
                          }`}
                        >
                          <child.icon className="w-4 h-4 flex-shrink-0" />
                          <span className="hidden lg:inline text-sm">{child.label}</span>
                          
                          {/* Badge especial para Reemplazos */}
                          {child.view === 'replacements' && (
                            <span className="absolute -top-1 -right-1 w-3 h-3 bg-red-500 rounded-full animate-pulse hidden lg:block" />
                          )}
                        </button>
                      ))}
                    </div>
                  )}
                </>
              ) : (
                /* Menú sin hijos (solo Dashboard) */
                <button
                  onClick={() => {
                    if (item.view) setCurrentView(item.view);
                  }}
                  className={`w-full flex items-center gap-3 px-4 py-3 rounded-button transition-all duration-200 relative ${
                    isActive
                      ? 'bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6] shadow-barca-1'
                      : 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-slate-700'
                  }`}
                >
                  <item.icon className="w-5 h-5 flex-shrink-0" />
                  <span className="hidden lg:inline">{item.label}</span>
                </button>
              )}
            </div>
          );
        })}
      </nav>

      {/* Footer */}
      <div className="p-4 border-t border-gray-200 dark:border-slate-700">
        <div className="text-xs text-gray-500 dark:text-gray-400 text-center hidden lg:block">
          v1.0.0 © 2024
        </div>
      </div>
    </aside>
  );
}