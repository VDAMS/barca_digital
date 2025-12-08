import { Users, Clock, Calendar, TrendingUp, AlertCircle, CheckCircle, DollarSign, UserCheck } from 'lucide-react';
import { AreaChart, Area, BarChart, Bar, PieChart, Pie, Cell, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend } from 'recharts';

const stats = [
  {
    icon: Users,
    label: 'Total Empleados',
    value: '248',
    change: '+12',
    changeType: 'positive',
    bgColor: 'bg-blue-100 dark:bg-blue-900/40',
    iconColor: 'text-blue-600 dark:text-blue-400',
  },
  {
    icon: Clock,
    label: 'Presentes Hoy',
    value: '231',
    change: '93%',
    changeType: 'positive',
    bgColor: 'bg-green-100 dark:bg-green-900/40',
    iconColor: 'text-green-600 dark:text-green-400',
  },
  {
    icon: Calendar,
    label: 'De Vacaciones',
    value: '17',
    change: '-3',
    changeType: 'neutral',
    bgColor: 'bg-[#14B8A6]/10 dark:bg-[#14B8A6]/30',
    iconColor: 'text-[#14B8A6] dark:text-[#2DD4BF]',
  },
  {
    icon: DollarSign,
    label: 'Nómina Mensual',
    value: '$458K',
    change: '+2.5%',
    changeType: 'positive',
    bgColor: 'bg-orange-100 dark:bg-orange-900/40',
    iconColor: 'text-orange-600 dark:text-orange-400',
  },
];

const attendanceData = [
  { month: 'Ene', asistencia: 92, ausencias: 8 },
  { month: 'Feb', asistencia: 89, ausencias: 11 },
  { month: 'Mar', asistencia: 94, ausencias: 6 },
  { month: 'Abr', asistencia: 91, ausencias: 9 },
  { month: 'May', asistencia: 93, ausencias: 7 },
  { month: 'Jun', asistencia: 95, ausencias: 5 },
];

const departmentData = [
  { name: 'Tecnología', empleados: 68, color: '#6366f1' },
  { name: 'Ventas', empleados: 52, color: '#10b981' },
  { name: 'Marketing', empleados: 34, color: '#f59e0b' },
  { name: 'RRHH', empleados: 18, color: '#ec4899' },
  { name: 'Operaciones', empleados: 45, color: '#06b6d4' },
  { name: 'Finanzas', empleados: 31, color: '#8b5cf6' },
];

const recentActivity = [
  { id: 1, type: 'join', user: 'María González', action: 'se unió a la empresa', time: 'Hace 2 horas', avatar: 'MG' },
  { id: 2, type: 'vacation', user: 'Carlos Ruiz', action: 'solicitó vacaciones', time: 'Hace 4 horas', avatar: 'CR' },
  { id: 3, type: 'document', user: 'Ana Martínez', action: 'subió un documento', time: 'Hace 5 horas', avatar: 'AM' },
  { id: 4, type: 'review', user: 'Pedro Silva', action: 'completó evaluación', time: 'Hace 1 día', avatar: 'PS' },
];

const pendingTasks = [
  { id: 1, task: 'Revisar solicitudes de vacaciones', count: 8, priority: 'high' },
  { id: 2, task: 'Aprobar nóminas de junio', count: 1, priority: 'high' },
  { id: 3, task: 'Completar evaluaciones pendientes', count: 12, priority: 'medium' },
  { id: 4, task: 'Actualizar documentos de empleados', count: 5, priority: 'low' },
];

export function HRDashboard() {
  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h2 className="text-gray-900 dark:text-white text-2xl">Dashboard de RRHH</h2>
        <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
          Vista general de la gestión de recursos humanos
        </p>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        {stats.map((stat, index) => (
          <div
            key={index}
            className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700 hover:shadow-lg transition-all"
          >
            <div className="flex items-start justify-between">
              <div className="flex-1">
                <p className="text-gray-500 dark:text-gray-400 text-sm">{stat.label}</p>
                <p className="text-3xl text-gray-900 dark:text-white mt-2">{stat.value}</p>
                <div className="flex items-center gap-1 mt-2">
                  <span className={`text-sm ${
                    stat.changeType === 'positive' ? 'text-green-600 dark:text-green-400' : 'text-gray-500 dark:text-gray-400'
                  }`}>
                    {stat.change}
                  </span>
                  <span className="text-xs text-gray-500 dark:text-gray-400">vs mes anterior</span>
                </div>
              </div>
              <div className={`${stat.bgColor} p-3 rounded-lg`}>
                <stat.icon className={`w-6 h-6 ${stat.iconColor}`} />
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Charts Row */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Attendance Chart */}
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white mb-4">Asistencia Mensual</h3>
          <ResponsiveContainer width="100%" height={300}>
            <AreaChart data={attendanceData}>
              <defs>
                <linearGradient id="colorAsistencia" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="5%" stopColor="#10b981" stopOpacity={0.3}/>
                  <stop offset="95%" stopColor="#10b981" stopOpacity={0}/>
                </linearGradient>
              </defs>
              <CartesianGrid strokeDasharray="3 3" stroke="#374151" opacity={0.1} />
              <XAxis dataKey="month" stroke="#9ca3af" />
              <YAxis stroke="#9ca3af" />
              <Tooltip 
                contentStyle={{ 
                  backgroundColor: '#1e293b', 
                  border: '1px solid #334155',
                  borderRadius: '8px',
                  color: '#fff'
                }}
              />
              <Area 
                type="monotone" 
                dataKey="asistencia" 
                stroke="#10b981" 
                fill="url(#colorAsistencia)"
                strokeWidth={2}
              />
            </AreaChart>
          </ResponsiveContainer>
        </div>

        {/* Department Distribution */}
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white mb-4">Distribución por Departamento</h3>
          <ResponsiveContainer width="100%" height={300}>
            <PieChart>
              <Pie
                data={departmentData}
                cx="50%"
                cy="50%"
                labelLine={false}
                label={({ name, percent }) => `${name} ${(percent * 100).toFixed(0)}%`}
                outerRadius={100}
                fill="#8884d8"
                dataKey="empleados"
              >
                {departmentData.map((entry, index) => (
                  <Cell key={`cell-${index}`} fill={entry.color} />
                ))}
              </Pie>
              <Tooltip 
                contentStyle={{ 
                  backgroundColor: '#1e293b', 
                  border: '1px solid #334155',
                  borderRadius: '8px',
                  color: '#fff'
                }}
              />
            </PieChart>
          </ResponsiveContainer>
        </div>
      </div>

      {/* Activity and Tasks Row */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Recent Activity */}
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white mb-4">Actividad Reciente</h3>
          <div className="space-y-4">
            {recentActivity.map((activity) => (
              <div key={activity.id} className="flex items-start gap-3 pb-4 border-b border-gray-200 dark:border-slate-700 last:border-0 last:pb-0">
                <div className="w-10 h-10 bg-gradient-to-br from-[#2563EB] to-[#14B8A6] rounded-full flex items-center justify-center text-white flex-shrink-0">
                  {activity.avatar}
                </div>
                <div className="flex-1 min-w-0">
                  <p className="text-sm text-gray-900 dark:text-white">
                    <span>{activity.user}</span>
                    {' '}
                    <span className="text-gray-500 dark:text-gray-400">{activity.action}</span>
                  </p>
                  <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">{activity.time}</p>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Pending Tasks */}
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <h3 className="text-gray-900 dark:text-white mb-4">Tareas Pendientes</h3>
          <div className="space-y-3">
            {pendingTasks.map((task) => (
              <div
                key={task.id}
                className="flex items-center justify-between p-4 bg-gray-50 dark:bg-slate-900 rounded-lg border border-gray-200 dark:border-slate-700 hover:bg-gray-100 dark:hover:bg-slate-800 transition-colors cursor-pointer"
              >
                <div className="flex items-center gap-3 flex-1">
                  <div className={`w-2 h-2 rounded-full ${
                    task.priority === 'high' ? 'bg-red-500' :
                    task.priority === 'medium' ? 'bg-orange-500' : 'bg-gray-400'
                  }`} />
                  <p className="text-sm text-gray-900 dark:text-white">{task.task}</p>
                </div>
                <span className="px-3 py-1 bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6] rounded-full text-xs">
                  {task.count}
                </span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}