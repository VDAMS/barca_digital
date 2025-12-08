import { useState } from 'react';
import { Calendar, Plus, Check, X, Clock, User } from 'lucide-react';

interface VacationRequest {
  id: string;
  employee: string;
  avatar: string;
  type: 'vacation' | 'sick' | 'personal';
  startDate: string;
  endDate: string;
  days: number;
  status: 'pending' | 'approved' | 'rejected';
  reason: string;
  requestDate: string;
}

const vacationRequests: VacationRequest[] = [
  {
    id: '1',
    employee: 'Carlos Ruiz',
    avatar: 'CR',
    type: 'vacation',
    startDate: '2024-12-15',
    endDate: '2024-12-22',
    days: 6,
    status: 'pending',
    reason: 'Vacaciones de fin de año',
    requestDate: '2024-11-28',
  },
  {
    id: '2',
    employee: 'Ana Martínez',
    avatar: 'AM',
    type: 'vacation',
    startDate: '2024-12-01',
    endDate: '2024-12-10',
    days: 8,
    status: 'approved',
    reason: 'Vacaciones programadas',
    requestDate: '2024-11-15',
  },
  {
    id: '3',
    employee: 'Laura Torres',
    avatar: 'LT',
    type: 'sick',
    startDate: '2024-12-02',
    endDate: '2024-12-03',
    days: 2,
    status: 'approved',
    reason: 'Enfermedad',
    requestDate: '2024-12-02',
  },
  {
    id: '4',
    employee: 'Javier Moreno',
    avatar: 'JM',
    type: 'personal',
    startDate: '2024-12-10',
    endDate: '2024-12-10',
    days: 1,
    status: 'pending',
    reason: 'Asuntos personales',
    requestDate: '2024-12-01',
  },
  {
    id: '5',
    employee: 'Pedro Silva',
    avatar: 'PS',
    type: 'vacation',
    startDate: '2024-11-20',
    endDate: '2024-11-25',
    days: 4,
    status: 'rejected',
    reason: 'Vacaciones familiares',
    requestDate: '2024-11-10',
  },
];

export function VacationsLeave() {
  const [filterStatus, setFilterStatus] = useState<'all' | 'pending' | 'approved' | 'rejected'>('all');

  const filteredRequests = vacationRequests.filter(req => {
    return filterStatus === 'all' || req.status === filterStatus;
  });

  const stats = {
    pending: vacationRequests.filter(r => r.status === 'pending').length,
    approved: vacationRequests.filter(r => r.status === 'approved').length,
    onVacation: 17,
    avgDays: 12.5,
  };

  const getTypeLabel = (type: string) => {
    switch (type) {
      case 'vacation':
        return 'Vacaciones';
      case 'sick':
        return 'Enfermedad';
      case 'personal':
        return 'Personal';
      default:
        return type;
    }
  };

  const getTypeColor = (type: string) => {
    switch (type) {
      case 'vacation':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400';
      case 'sick':
        return 'bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400';
      case 'personal':
        return 'bg-purple-100 dark:bg-purple-900/30 text-purple-700 dark:text-purple-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'pending':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      case 'approved':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'rejected':
        return 'bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getStatusLabel = (status: string) => {
    switch (status) {
      case 'pending':
        return 'Pendiente';
      case 'approved':
        return 'Aprobada';
      case 'rejected':
        return 'Rechazada';
      default:
        return status;
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Vacaciones y Ausencias</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            Gestión de solicitudes y calendario
          </p>
        </div>
        
        <button className="flex items-center gap-2 bg-indigo-600 hover:bg-indigo-700 text-white px-4 py-2 rounded-lg transition-colors">
          <Plus className="w-5 h-5" />
          Nueva Solicitud
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Pendientes</p>
              <p className="text-3xl text-orange-600 dark:text-orange-400 mt-2">{stats.pending}</p>
            </div>
            <div className="bg-orange-100 dark:bg-orange-900/40 p-3 rounded-lg">
              <Clock className="w-6 h-6 text-orange-600 dark:text-orange-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Aprobadas</p>
              <p className="text-3xl text-green-600 dark:text-green-400 mt-2">{stats.approved}</p>
            </div>
            <div className="bg-green-100 dark:bg-green-900/40 p-3 rounded-lg">
              <Check className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">De Vacaciones</p>
              <p className="text-3xl text-purple-600 dark:text-purple-400 mt-2">{stats.onVacation}</p>
            </div>
            <div className="bg-purple-100 dark:bg-purple-900/40 p-3 rounded-lg">
              <User className="w-6 h-6 text-purple-600 dark:text-purple-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Promedio Días/Año</p>
              <p className="text-3xl text-blue-600 dark:text-blue-400 mt-2">{stats.avgDays}</p>
            </div>
            <div className="bg-blue-100 dark:bg-blue-900/40 p-3 rounded-lg">
              <Calendar className="w-6 h-6 text-blue-600 dark:text-blue-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
        <div className="flex gap-2">
          <button
            onClick={() => setFilterStatus('all')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'all'
                ? 'bg-indigo-100 dark:bg-indigo-900/30 text-indigo-600 dark:text-indigo-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Todas
          </button>
          <button
            onClick={() => setFilterStatus('pending')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'pending'
                ? 'bg-orange-100 dark:bg-orange-900/30 text-orange-600 dark:text-orange-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Pendientes ({stats.pending})
          </button>
          <button
            onClick={() => setFilterStatus('approved')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'approved'
                ? 'bg-green-100 dark:bg-green-900/30 text-green-600 dark:text-green-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Aprobadas
          </button>
          <button
            onClick={() => setFilterStatus('rejected')}
            className={`px-4 py-2 rounded-lg transition-colors ${
              filterStatus === 'rejected'
                ? 'bg-red-100 dark:bg-red-900/30 text-red-600 dark:text-red-400'
                : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
            }`}
          >
            Rechazadas
          </button>
        </div>
      </div>

      {/* Requests List */}
      <div className="space-y-4">
        {filteredRequests.map((request) => (
          <div
            key={request.id}
            className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700 hover:shadow-lg transition-all"
          >
            <div className="flex items-start justify-between">
              <div className="flex items-start gap-4 flex-1">
                <div className="w-12 h-12 bg-gradient-to-br from-indigo-500 to-purple-500 rounded-full flex items-center justify-center text-white flex-shrink-0">
                  {request.avatar}
                </div>
                
                <div className="flex-1">
                  <div className="flex items-center gap-3 mb-2">
                    <h3 className="text-gray-900 dark:text-white">{request.employee}</h3>
                    <span className={`inline-block px-3 py-1 rounded-full text-xs ${getTypeColor(request.type)}`}>
                      {getTypeLabel(request.type)}
                    </span>
                    <span className={`inline-block px-3 py-1 rounded-full text-xs ${getStatusColor(request.status)}`}>
                      {getStatusLabel(request.status)}
                    </span>
                  </div>
                  
                  <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mt-3">
                    <div>
                      <p className="text-xs text-gray-500 dark:text-gray-400">Período</p>
                      <p className="text-sm text-gray-900 dark:text-white mt-1">
                        {new Date(request.startDate).toLocaleDateString('es-ES', { day: '2-digit', month: 'short' })}
                        {' - '}
                        {new Date(request.endDate).toLocaleDateString('es-ES', { day: '2-digit', month: 'short', year: 'numeric' })}
                      </p>
                    </div>
                    
                    <div>
                      <p className="text-xs text-gray-500 dark:text-gray-400">Días solicitados</p>
                      <p className="text-sm text-gray-900 dark:text-white mt-1">{request.days} días laborables</p>
                    </div>
                    
                    <div>
                      <p className="text-xs text-gray-500 dark:text-gray-400">Fecha de solicitud</p>
                      <p className="text-sm text-gray-900 dark:text-white mt-1">
                        {new Date(request.requestDate).toLocaleDateString('es-ES', { day: '2-digit', month: 'short', year: 'numeric' })}
                      </p>
                    </div>
                  </div>
                  
                  <div className="mt-3">
                    <p className="text-xs text-gray-500 dark:text-gray-400">Motivo</p>
                    <p className="text-sm text-gray-900 dark:text-white mt-1">{request.reason}</p>
                  </div>
                </div>
              </div>

              {request.status === 'pending' && (
                <div className="flex gap-2 ml-4">
                  <button className="flex items-center gap-2 px-4 py-2 bg-green-600 hover:bg-green-700 text-white rounded-lg transition-colors">
                    <Check className="w-4 h-4" />
                    Aprobar
                  </button>
                  <button className="flex items-center gap-2 px-4 py-2 bg-red-600 hover:bg-red-700 text-white rounded-lg transition-colors">
                    <X className="w-4 h-4" />
                    Rechazar
                  </button>
                </div>
              )}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
