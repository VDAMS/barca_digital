import { useState } from 'react';
import { Bell, Check, X, AlertCircle, Calendar, Clock, User, Send, Filter } from 'lucide-react';
import { toast } from 'sonner@2.0.3';

interface Notification {
  id: string;
  type: 'shift_assigned' | 'shift_change' | 'reminder' | 'confirmation_pending' | 'replacement_found';
  title: string;
  message: string;
  timestamp: Date;
  read: boolean;
  employee?: {
    id: string;
    name: string;
  };
  shift?: {
    date: string;
    client: string;
    time: string;
  };
  actionRequired?: boolean;
}

const mockNotifications: Notification[] = [
  {
    id: '1',
    type: 'confirmation_pending',
    title: 'Confirmación Pendiente',
    message: 'Carlos Muñoz debe confirmar su turno en CMPC Laja para el 05/12',
    timestamp: new Date(Date.now() - 1000 * 60 * 30),
    read: false,
    employee: { id: 'emp001', name: 'Carlos Muñoz' },
    shift: { date: '2024-12-05', client: 'CMPC Laja', time: '08:00' },
    actionRequired: true,
  },
  {
    id: '2',
    type: 'shift_assigned',
    title: 'Nuevo Turno Asignado',
    message: 'Se asignó turno Noche en Arauco Valdivia a María González',
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 2),
    read: false,
    employee: { id: 'emp002', name: 'María González' },
    shift: { date: '2024-12-07', client: 'Arauco Valdivia', time: '20:00' },
    actionRequired: false,
  },
  {
    id: '3',
    type: 'reminder',
    title: 'Recordatorio de Turno',
    message: 'Pedro Silva tiene turno en 24 horas en CMPC Laja',
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 4),
    read: true,
    employee: { id: 'emp003', name: 'Pedro Silva' },
    shift: { date: '2024-12-04', client: 'CMPC Laja', time: '08:00' },
    actionRequired: false,
  },
  {
    id: '4',
    type: 'replacement_found',
    title: 'Reemplazo Encontrado',
    message: 'Se encontró reemplazo para Juan Pérez en turno del 06/12',
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 6),
    read: true,
    employee: { id: 'emp004', name: 'Juan Pérez' },
    shift: { date: '2024-12-06', client: 'Arauco Constitución', time: '20:00' },
    actionRequired: false,
  },
  {
    id: '5',
    type: 'shift_change',
    title: 'Cambio de Horario',
    message: 'El turno de Ana Martínez cambió de 08:00 a 14:30',
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 8),
    read: true,
    employee: { id: 'emp005', name: 'Ana Martínez' },
    shift: { date: '2024-12-08', client: 'CMPC Laja', time: '14:30' },
    actionRequired: false,
  },
];

export function NotificationCenter() {
  const [notifications, setNotifications] = useState(mockNotifications);
  const [filterType, setFilterType] = useState<'all' | 'unread' | 'action_required'>('all');
  const [showSendModal, setShowSendModal] = useState(false);

  const unreadCount = notifications.filter(n => !n.read).length;
  const actionRequiredCount = notifications.filter(n => n.actionRequired && !n.read).length;

  const filteredNotifications = notifications.filter(n => {
    if (filterType === 'unread') return !n.read;
    if (filterType === 'action_required') return n.actionRequired;
    return true;
  }).sort((a, b) => b.timestamp.getTime() - a.timestamp.getTime());

  const markAsRead = (id: string) => {
    setNotifications(prev => prev.map(n => 
      n.id === id ? { ...n, read: true } : n
    ));
  };

  const markAllAsRead = () => {
    setNotifications(prev => prev.map(n => ({ ...n, read: true })));
    toast.success('Todas las notificaciones marcadas como leídas');
  };

  const deleteNotification = (id: string) => {
    setNotifications(prev => prev.filter(n => n.id !== id));
    toast.success('Notificación eliminada');
  };

  const getNotificationIcon = (type: string) => {
    switch (type) {
      case 'shift_assigned':
        return <Calendar className="w-5 h-5 text-[#2563EB]" />;
      case 'shift_change':
        return <AlertCircle className="w-5 h-5 text-yellow-500" />;
      case 'reminder':
        return <Clock className="w-5 h-5 text-[#14B8A6]" />;
      case 'confirmation_pending':
        return <AlertCircle className="w-5 h-5 text-yellow-500" />;
      case 'replacement_found':
        return <User className="w-5 h-5 text-green-500" />;
      default:
        return <Bell className="w-5 h-5 text-gray-500" />;
    }
  };

  const getNotificationColor = (type: string) => {
    switch (type) {
      case 'shift_assigned':
        return 'bg-[#2563EB]/10 dark:bg-[#2563EB]/20';
      case 'shift_change':
        return 'bg-yellow-100 dark:bg-yellow-900/30';
      case 'reminder':
        return 'bg-[#14B8A6]/10 dark:bg-[#14B8A6]/20';
      case 'confirmation_pending':
        return 'bg-yellow-100 dark:bg-yellow-900/30';
      case 'replacement_found':
        return 'bg-green-100 dark:bg-green-900/30';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30';
    }
  };

  const formatTimestamp = (date: Date) => {
    const now = new Date();
    const diff = now.getTime() - date.getTime();
    const minutes = Math.floor(diff / 60000);
    const hours = Math.floor(minutes / 60);
    const days = Math.floor(hours / 24);

    if (minutes < 60) return `Hace ${minutes} min`;
    if (hours < 24) return `Hace ${hours}h`;
    if (days === 1) return 'Ayer';
    if (days < 7) return `Hace ${days} días`;
    return date.toLocaleDateString('es-CL', { day: 'numeric', month: 'short' });
  };

  const sendMassNotification = (message: string, recipients: string) => {
    toast.success(`Notificación enviada a ${recipients}`);
    setShowSendModal(false);
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Centro de Notificaciones</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            {unreadCount} sin leer • {actionRequiredCount} requieren acción
          </p>
        </div>
        <div className="flex gap-2">
          <button
            onClick={markAllAsRead}
            disabled={unreadCount === 0}
            className="flex items-center gap-2 px-4 py-2 bg-gray-200 dark:bg-slate-700 text-gray-700 dark:text-gray-300 rounded-lg hover:bg-gray-300 dark:hover:bg-slate-600 transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
          >
            <Check className="w-4 h-4" />
            Marcar todas como leídas
          </button>
          <button
            onClick={() => setShowSendModal(true)}
            className="flex items-center gap-2 px-4 py-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white rounded-lg transition-colors"
          >
            <Send className="w-4 h-4" />
            Enviar Notificación
          </button>
        </div>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm text-gray-500 dark:text-gray-400">Total</p>
              <p className="text-2xl text-gray-900 dark:text-white mt-1">{notifications.length}</p>
            </div>
            <div className="w-12 h-12 bg-[#2563EB]/10 dark:bg-[#2563EB]/20 rounded-lg flex items-center justify-center">
              <Bell className="w-6 h-6 text-[#2563EB] dark:text-[#3B82F6]" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm text-gray-500 dark:text-gray-400">Sin Leer</p>
              <p className="text-2xl text-gray-900 dark:text-white mt-1">{unreadCount}</p>
            </div>
            <div className="w-12 h-12 bg-yellow-100 dark:bg-yellow-900/30 rounded-lg flex items-center justify-center">
              <AlertCircle className="w-6 h-6 text-yellow-600 dark:text-yellow-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700">
          <div className="flex items-center justify-between">
            <div>
              <p className="text-sm text-gray-500 dark:text-gray-400">Requieren Acción</p>
              <p className="text-2xl text-gray-900 dark:text-white mt-1">{actionRequiredCount}</p>
            </div>
            <div className="w-12 h-12 bg-red-100 dark:bg-red-900/30 rounded-lg flex items-center justify-center">
              <AlertCircle className="w-6 h-6 text-red-600 dark:text-red-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="flex gap-2">
        <button
          onClick={() => setFilterType('all')}
          className={`px-4 py-2 rounded-lg transition-colors ${
            filterType === 'all'
              ? 'bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6]'
              : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
          }`}
        >
          Todas ({notifications.length})
        </button>
        <button
          onClick={() => setFilterType('unread')}
          className={`px-4 py-2 rounded-lg transition-colors ${
            filterType === 'unread'
              ? 'bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6]'
              : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
          }`}
        >
          Sin Leer ({unreadCount})
        </button>
        <button
          onClick={() => setFilterType('action_required')}
          className={`px-4 py-2 rounded-lg transition-colors ${
            filterType === 'action_required'
              ? 'bg-[#2563EB]/10 dark:bg-[#2563EB]/20 text-[#2563EB] dark:text-[#3B82F6]'
              : 'bg-gray-100 dark:bg-slate-700 text-gray-600 dark:text-gray-400'
          }`}
        >
          Requieren Acción ({actionRequiredCount})
        </button>
      </div>

      {/* Notifications List */}
      <div className="space-y-2">
        {filteredNotifications.map((notification) => (
          <div
            key={notification.id}
            className={`bg-white dark:bg-slate-800 rounded-xl p-4 border border-gray-200 dark:border-slate-700 transition-all hover:shadow-md ${
              !notification.read ? 'ring-2 ring-[#2563EB]/20' : ''
            }`}
          >
            <div className="flex items-start gap-4">
              <div className={`w-10 h-10 ${getNotificationColor(notification.type)} rounded-lg flex items-center justify-center flex-shrink-0`}>
                {getNotificationIcon(notification.type)}
              </div>
              
              <div className="flex-1 min-w-0">
                <div className="flex items-start justify-between mb-1">
                  <div className="flex items-center gap-2">
                    <h3 className="text-gray-900 dark:text-white">{notification.title}</h3>
                    {!notification.read && (
                      <span className="w-2 h-2 bg-[#2563EB] rounded-full"></span>
                    )}
                    {notification.actionRequired && (
                      <span className="px-2 py-0.5 bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400 rounded text-xs">
                        Acción requerida
                      </span>
                    )}
                  </div>
                  <span className="text-xs text-gray-500 dark:text-gray-400 whitespace-nowrap ml-2">
                    {formatTimestamp(notification.timestamp)}
                  </span>
                </div>
                
                <p className="text-sm text-gray-600 dark:text-gray-400 mb-2">
                  {notification.message}
                </p>

                {notification.shift && (
                  <div className="flex items-center gap-4 text-xs text-gray-500 dark:text-gray-400">
                    <span className="flex items-center gap-1">
                      <Calendar className="w-3 h-3" />
                      {new Date(notification.shift.date).toLocaleDateString('es-CL')}
                    </span>
                    <span className="flex items-center gap-1">
                      <Clock className="w-3 h-3" />
                      {notification.shift.time}
                    </span>
                    <span>{notification.shift.client}</span>
                  </div>
                )}
              </div>

              <div className="flex gap-2 flex-shrink-0">
                {!notification.read && (
                  <button
                    onClick={() => markAsRead(notification.id)}
                    className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors"
                    title="Marcar como leída"
                  >
                    <Check className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                  </button>
                )}
                <button
                  onClick={() => deleteNotification(notification.id)}
                  className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-lg transition-colors"
                  title="Eliminar"
                >
                  <X className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                </button>
              </div>
            </div>
          </div>
        ))}

        {filteredNotifications.length === 0 && (
          <div className="bg-white dark:bg-slate-800 rounded-xl p-12 text-center border border-gray-200 dark:border-slate-700">
            <Bell className="w-12 h-12 text-gray-400 mx-auto mb-4" />
            <h3 className="text-gray-900 dark:text-white mb-2">No hay notificaciones</h3>
            <p className="text-gray-500 dark:text-gray-400">
              {filterType === 'unread' && 'Todas las notificaciones están leídas'}
              {filterType === 'action_required' && 'No hay notificaciones que requieran acción'}
              {filterType === 'all' && 'No tienes notificaciones aún'}
            </p>
          </div>
        )}
      </div>

      {/* Modal de envío masivo */}
      {showSendModal && (
        <div className="fixed inset-0 bg-black/50 backdrop-blur-sm flex items-center justify-center z-50 p-4">
          <div className="bg-white dark:bg-slate-800 rounded-xl p-6 max-w-lg w-full border border-gray-200 dark:border-slate-700">
            <h3 className="text-xl text-gray-900 dark:text-white mb-4">Enviar Notificación Masiva</h3>
            
            <div className="space-y-4 mb-6">
              <div>
                <label className="block text-sm text-gray-700 dark:text-gray-300 mb-2">
                  Destinatarios
                </label>
                <select className="w-full px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white">
                  <option>Todos los empleados</option>
                  <option>Operarios</option>
                  <option>Supervisores</option>
                  <option>Choferes</option>
                  <option>Empleados con turnos pendientes</option>
                </select>
              </div>

              <div>
                <label className="block text-sm text-gray-700 dark:text-gray-300 mb-2">
                  Tipo de notificación
                </label>
                <select className="w-full px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white">
                  <option>Recordatorio de turno</option>
                  <option>Cambio de horario</option>
                  <option>Anuncio general</option>
                  <option>Confirmación requerida</option>
                </select>
              </div>

              <div>
                <label className="block text-sm text-gray-700 dark:text-gray-300 mb-2">
                  Mensaje
                </label>
                <textarea
                  className="w-full px-4 py-2 bg-gray-50 dark:bg-slate-900 border border-gray-200 dark:border-slate-700 rounded-lg text-gray-900 dark:text-white resize-none"
                  rows={4}
                  placeholder="Escribe el mensaje de la notificación..."
                />
              </div>
            </div>

            <div className="flex gap-2">
              <button
                onClick={() => setShowSendModal(false)}
                className="flex-1 px-4 py-2 bg-gray-200 dark:bg-slate-700 text-gray-700 dark:text-gray-300 rounded-lg hover:bg-gray-300 dark:hover:bg-slate-600 transition-colors"
              >
                Cancelar
              </button>
              <button
                onClick={() => sendMassNotification('Mensaje de prueba', 'Todos los empleados')}
                className="flex-1 px-4 py-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white rounded-lg transition-colors flex items-center justify-center gap-2"
              >
                <Send className="w-4 h-4" />
                Enviar
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
