import { Users, UserCheck, ClipboardList, AlertTriangle } from 'lucide-react';

const stats = [
  {
    icon: Users,
    label: 'Cuadrillas Activas',
    value: '21',
    color: 'blue',
    bgLight: 'bg-blue-50',
    bgDark: 'bg-blue-900/20',
    textColor: 'text-blue-600 dark:text-blue-400',
    iconBg: 'bg-blue-100 dark:bg-blue-900/40',
  },
  {
    icon: UserCheck,
    label: 'Trabajadores Disponibles',
    value: '399',
    color: 'green',
    bgLight: 'bg-green-50',
    bgDark: 'bg-green-900/20',
    textColor: 'text-green-600 dark:text-green-400',
    iconBg: 'bg-green-100 dark:bg-green-900/40',
  },
  {
    icon: ClipboardList,
    label: 'Tareas Hoy',
    value: '138',
    color: 'purple',
    bgLight: 'bg-purple-50',
    bgDark: 'bg-purple-900/20',
    textColor: 'text-purple-600 dark:text-purple-400',
    iconBg: 'bg-purple-100 dark:bg-purple-900/40',
  },
  {
    icon: AlertTriangle,
    label: 'Servicios SPOT',
    value: '7',
    color: 'red',
    bgLight: 'bg-red-50',
    bgDark: 'bg-red-900/20',
    textColor: 'text-red-600 dark:text-red-400',
    iconBg: 'bg-red-100 dark:bg-red-900/40',
    alert: true,
    alertText: 'ALERTA SPOT - 7 Servicios Activos',
  },
];

export function StatsCards() {
  return (
    <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
      {stats.map((stat, index) => (
        <div
          key={index}
          className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700 hover:shadow-lg transition-all duration-300 relative overflow-hidden"
        >
          {stat.alert && (
            <div className="absolute top-0 right-0 left-0 h-1 bg-gradient-to-r from-red-500 to-orange-500"></div>
          )}
          
          <div className="flex items-start justify-between">
            <div className="flex-1">
              <p className="text-gray-500 dark:text-gray-400 text-sm mb-2">
                {stat.label}
              </p>
              <p className={`text-3xl ${stat.textColor}`}>
                {stat.value}
              </p>
              {stat.alert && (
                <div className="mt-3 pt-3 border-t border-gray-200 dark:border-slate-700">
                  <p className="text-xs text-red-600 dark:text-red-400 flex items-center gap-1">
                    <AlertTriangle className="w-3 h-3" />
                    {stat.alertText}
                  </p>
                </div>
              )}
            </div>
            
            <div className={`${stat.iconBg} p-3 rounded-lg`}>
              <stat.icon className={`w-6 h-6 ${stat.textColor}`} />
            </div>
          </div>
        </div>
      ))}
    </div>
  );
}
