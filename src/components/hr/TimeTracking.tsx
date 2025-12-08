import { useState } from 'react';
import { Clock, Calendar, TrendingUp, Download, Filter, CheckCircle, XCircle, AlertCircle } from 'lucide-react';

interface TimeEntry {
  id: string;
  employee: string;
  avatar: string;
  date: string;
  checkIn: string;
  checkOut: string;
  totalHours: string;
  status: 'on-time' | 'late' | 'absent';
  location: string;
}

const timeEntries: TimeEntry[] = [
  {
    id: '1',
    employee: 'María González',
    avatar: 'MG',
    date: '2024-12-03',
    checkIn: '09:00',
    checkOut: '18:00',
    totalHours: '8h',
    status: 'on-time',
    location: 'Oficina Madrid',
  },
  {
    id: '2',
    employee: 'Carlos Ruiz',
    avatar: 'CR',
    date: '2024-12-03',
    checkIn: '09:15',
    checkOut: '18:30',
    totalHours: '8h 15m',
    status: 'late',
    location: 'Oficina Barcelona',
  },
  {
    id: '3',
    employee: 'Ana Martínez',
    avatar: 'AM',
    date: '2024-12-03',
    checkIn: '-',
    checkOut: '-',
    totalHours: '0h',
    status: 'absent',
    location: '-',
  },
  {
    id: '4',
    employee: 'Pedro Silva',
    avatar: 'PS',
    date: '2024-12-03',
    checkIn: '08:55',
    checkOut: '17:45',
    totalHours: '7h 50m',
    status: 'on-time',
    location: 'Remoto',
  },
  {
    id: '5',
    employee: 'Laura Torres',
    avatar: 'LT',
    date: '2024-12-03',
    checkIn: '09:00',
    checkOut: '18:15',
    totalHours: '8h 15m',
    status: 'on-time',
    location: 'Oficina Madrid',
  },
];

const weeklyStats = [
  { day: 'Lun', presente: 235, ausente: 13 },
  { day: 'Mar', presente: 238, ausente: 10 },
  { day: 'Mié', presente: 231, ausente: 17 },
  { day: 'Jue', presente: 242, ausente: 6 },
  { day: 'Vie', presente: 228, ausente: 20 },
];

export function TimeTracking() {
  const [selectedDate, setSelectedDate] = useState('2024-12-03');
  const [filterStatus, setFilterStatus] = useState<'all' | 'on-time' | 'late' | 'absent'>('all');

  const filteredEntries = timeEntries.filter(entry => {
    return filterStatus === 'all' || entry.status === filterStatus;
  });

  const stats = {
    present: timeEntries.filter(e => e.status !== 'absent').length,
    late: timeEntries.filter(e => e.status === 'late').length,
    absent: timeEntries.filter(e => e.status === 'absent').length,
    avgHours: '8.2h',
  };

  const getStatusIcon = (status: string) => {
    switch (status) {
      case 'on-time':
        return <CheckCircle className="w-5 h-5 text-green-500" />;
      case 'late':
        return <AlertCircle className="w-5 h-5 text-orange-500" />;
      case 'absent':
        return <XCircle className="w-5 h-5 text-red-500" />;
      default:
        return null;
    }
  };

  const getStatusLabel = (status: string) => {
    switch (status) {
      case 'on-time':
        return 'A tiempo';
      case 'late':
        return 'Tarde';
      case 'absent':
        return 'Ausente';
      default:
        return status;
    }
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'on-time':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'late':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      case 'absent':
        return 'bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Control de Asistencia</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Gestión de fichajes y horarios
          </p>
        </div>
        
        <button className="flex items-center gap-2 bg-indigo-600 hover:bg-indigo-700 text-white px-4 py-2 rounded-lg transition-colors">
          <Download className="w-5 h-5" />
          Exportar Reporte
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Presentes Hoy</p>
              <p className="text-3xl text-green-600 dark:text-green-400 mt-2">{stats.present}</p>
            </div>
            <div className="bg-green-100 dark:bg-green-900/40 p-3 rounded-lg">
              <CheckCircle className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Llegadas Tarde</p>
              <p className="text-3xl text-orange-600 dark:text-orange-400 mt-2">{stats.late}</p>
            </div>
            <div className="bg-orange-100 dark:bg-orange-900/40 p-3 rounded-lg">
              <AlertCircle className="w-6 h-6 text-orange-600 dark:text-orange-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Ausentes</p>
              <p className="text-3xl text-red-600 dark:text-red-400 mt-2">{stats.absent}</p>
            </div>
            <div className="bg-red-100 dark:bg-red-900/40 p-3 rounded-lg">
              <XCircle className="w-6 h-6 text-red-600 dark:text-red-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Promedio Horas</p>
              <p className="text-3xl text-blue-600 dark:text-blue-400 mt-2">{stats.avgHours}</p>
            </div>
            <div className="bg-blue-100 dark:bg-blue-900/40 p-3 rounded-lg">
              <Clock className="w-6 h-6 text-blue-600 dark:text-blue-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Weekly Overview */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
        <h3 className="text-gray-900 dark:text-white mb-4">Resumen Semanal</h3>
        <div className="grid grid-cols-5 gap-4">
          {weeklyStats.map((day) => (
            <div key={day.day} className="text-center">
              <p className="text-sm text-gray-500 dark:text-gray-400 mb-2">{day.day}</p>
              <div className="bg-gray-100 dark:bg-slate-900 rounded-lg p-4">
                <p className="text-green-600 dark:text-green-400">{day.presente}</p>
                <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">Presentes</p>
                {day.ausente > 0 && (
                  <p className="text-red-600 dark:text-red-400 text-xs mt-2">{day.ausente} ausentes</p>
                )}
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex flex-col md:flex-row gap-4 items-center">
          <div className="flex items-center gap-2">
            <Calendar className="w-5 h-5 text-gray-400" />
            <input
              type="date"
              value={selectedDate}
              onChange={(e) => setSelectedDate(e.target.value)}
              className="px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-indigo-500"
            />
          </div>

          <div className="flex gap-2 flex-1">
            <button
              onClick={() => setFilterStatus('all')}
              className={`px-4 py-2 rounded-lg transition-colors ${
                filterStatus === 'all'
                  ? 'bg-indigo-100 dark:bg-indigo-900/30 text-indigo-600 dark:text-indigo-400'
                  : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
              }`}
            >
              Todos
            </button>
            <button
              onClick={() => setFilterStatus('on-time')}
              className={`px-4 py-2 rounded-lg transition-colors ${
                filterStatus === 'on-time'
                  ? 'bg-green-100 dark:bg-green-900/30 text-green-600 dark:text-green-400'
                  : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
              }`}
            >
              A tiempo
            </button>
            <button
              onClick={() => setFilterStatus('late')}
              className={`px-4 py-2 rounded-lg transition-colors ${
                filterStatus === 'late'
                  ? 'bg-orange-100 dark:bg-orange-900/30 text-orange-600 dark:text-orange-400'
                  : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
              }`}
            >
              Tarde
            </button>
            <button
              onClick={() => setFilterStatus('absent')}
              className={`px-4 py-2 rounded-lg transition-colors ${
                filterStatus === 'absent'
                  ? 'bg-red-100 dark:bg-red-900/30 text-red-600 dark:text-red-400'
                  : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
              }`}
            >
              Ausentes
            </button>
          </div>
        </div>
      </div>

      {/* Time Entries Table */}
      <div className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden">
        <table className="w-full">
          <thead className="bg-gray-50 dark:bg-slate-900 border-b border-gray-200 dark:border-slate-700">
            <tr>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Empleado
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Fecha
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Entrada
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Salida
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Total Horas
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Ubicación
              </th>
              <th className="px-6 py-3 text-left text-xs text-gray-500 dark:text-gray-400 uppercase tracking-wider">
                Estado
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200 dark:divide-slate-700">
            {filteredEntries.map((entry) => (
              <tr key={entry.id} className="hover:bg-gray-50 dark:hover:bg-slate-900 transition-colors">
                <td className="px-6 py-4 whitespace-nowrap">
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 bg-gradient-to-br from-indigo-500 to-purple-500 rounded-full flex items-center justify-center text-white">
                      {entry.avatar}
                    </div>
                    <p className="text-sm text-gray-900 dark:text-white">{entry.employee}</p>
                  </div>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">
                    {new Date(entry.date).toLocaleDateString('es-ES', { day: '2-digit', month: 'short', year: 'numeric' })}
                  </p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">{entry.checkIn}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">{entry.checkOut}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">{entry.totalHours}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <p className="text-sm text-gray-900 dark:text-white">{entry.location}</p>
                </td>
                <td className="px-6 py-4 whitespace-nowrap">
                  <div className="flex items-center gap-2">
                    {getStatusIcon(entry.status)}
                    <span className={`inline-block px-3 py-1 rounded-full text-xs ${getStatusColor(entry.status)}`}>
                      {getStatusLabel(entry.status)}
                    </span>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
