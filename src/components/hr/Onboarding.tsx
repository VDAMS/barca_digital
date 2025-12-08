import { useState } from 'react';
import { ClipboardList, CheckCircle, Circle, Clock, User, Calendar } from 'lucide-react';

interface OnboardingTask {
  id: string;
  title: string;
  description: string;
  completed: boolean;
  dueDate?: string;
}

interface OnboardingProcess {
  id: string;
  employee: string;
  avatar: string;
  position: string;
  department: string;
  startDate: string;
  progress: number;
  status: 'active' | 'completed' | 'pending';
  tasks: OnboardingTask[];
}

const onboardingProcesses: OnboardingProcess[] = [
  {
    id: '1',
    employee: 'Sofía Ramírez',
    avatar: 'SR',
    position: 'Frontend Developer',
    department: 'Tecnología',
    startDate: '2024-12-10',
    progress: 75,
    status: 'active',
    tasks: [
      {
        id: 't1',
        title: 'Configuración de equipo',
        description: 'Laptop, accesos y herramientas',
        completed: true,
      },
      {
        id: 't2',
        title: 'Documentación firmada',
        description: 'Contrato y políticas de empresa',
        completed: true,
      },
      {
        id: 't3',
        title: 'Formación inicial',
        description: 'Cultura empresarial y procedimientos',
        completed: true,
      },
      {
        id: 't4',
        title: 'Reunión con el equipo',
        description: 'Presentación con compañeros',
        completed: false,
        dueDate: '2024-12-05',
      },
      {
        id: 't5',
        title: 'Primer proyecto asignado',
        description: 'Asignación de tareas iniciales',
        completed: false,
        dueDate: '2024-12-08',
      },
    ],
  },
  {
    id: '2',
    employee: 'Diego Fernández',
    avatar: 'DF',
    position: 'Sales Representative',
    department: 'Ventas',
    startDate: '2024-12-01',
    progress: 100,
    status: 'completed',
    tasks: [
      {
        id: 't1',
        title: 'Configuración de equipo',
        description: 'Laptop, accesos y herramientas',
        completed: true,
      },
      {
        id: 't2',
        title: 'Documentación firmada',
        description: 'Contrato y políticas de empresa',
        completed: true,
      },
      {
        id: 't3',
        title: 'Formación de producto',
        description: 'Conocimiento de productos y servicios',
        completed: true,
      },
      {
        id: 't4',
        title: 'Capacitación en CRM',
        description: 'Uso de herramientas de ventas',
        completed: true,
      },
      {
        id: 't5',
        title: 'Primera reunión con cliente',
        description: 'Acompañamiento en reunión',
        completed: true,
      },
    ],
  },
  {
    id: '3',
    employee: 'Carmen Ortiz',
    avatar: 'CO',
    position: 'Marketing Specialist',
    department: 'Marketing',
    startDate: '2024-12-15',
    progress: 0,
    status: 'pending',
    tasks: [
      {
        id: 't1',
        title: 'Configuración de equipo',
        description: 'Laptop, accesos y herramientas',
        completed: false,
        dueDate: '2024-12-15',
      },
      {
        id: 't2',
        title: 'Documentación firmada',
        description: 'Contrato y políticas de empresa',
        completed: false,
        dueDate: '2024-12-15',
      },
      {
        id: 't3',
        title: 'Formación inicial',
        description: 'Cultura empresarial y procedimientos',
        completed: false,
        dueDate: '2024-12-16',
      },
      {
        id: 't4',
        title: 'Tour de la oficina',
        description: 'Conocer las instalaciones',
        completed: false,
        dueDate: '2024-12-15',
      },
    ],
  },
];

export function Onboarding() {
  const [selectedProcess, setSelectedProcess] = useState<string | null>(null);

  const stats = {
    active: onboardingProcesses.filter(p => p.status === 'active').length,
    completed: onboardingProcesses.filter(p => p.status === 'completed').length,
    pending: onboardingProcesses.filter(p => p.status === 'pending').length,
    avgProgress: Math.round(
      onboardingProcesses.reduce((sum, p) => sum + p.progress, 0) / onboardingProcesses.length
    ),
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'active':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400';
      case 'completed':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'pending':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getStatusLabel = (status: string) => {
    switch (status) {
      case 'active':
        return 'En proceso';
      case 'completed':
        return 'Completado';
      case 'pending':
        return 'Pendiente';
      default:
        return status;
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <h2 className="text-gray-900 dark:text-white text-2xl">Onboarding</h2>
        <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
          Gestión de incorporación de nuevos empleados
        </p>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-4 gap-6">
        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">En Proceso</p>
              <p className="text-3xl text-blue-600 dark:text-blue-400 mt-2">{stats.active}</p>
            </div>
            <div className="bg-blue-100 dark:bg-blue-900/40 p-3 rounded-lg">
              <Clock className="w-6 h-6 text-blue-600 dark:text-blue-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Completados</p>
              <p className="text-3xl text-green-600 dark:text-green-400 mt-2">{stats.completed}</p>
            </div>
            <div className="bg-green-100 dark:bg-green-900/40 p-3 rounded-lg">
              <CheckCircle className="w-6 h-6 text-green-600 dark:text-green-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Pendientes</p>
              <p className="text-3xl text-orange-600 dark:text-orange-400 mt-2">{stats.pending}</p>
            </div>
            <div className="bg-orange-100 dark:bg-orange-900/40 p-3 rounded-lg">
              <User className="w-6 h-6 text-orange-600 dark:text-orange-400" />
            </div>
          </div>
        </div>

        <div className="bg-white dark:bg-slate-800 rounded-xl p-6 border border-gray-200 dark:border-slate-700">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-gray-500 dark:text-gray-400 text-sm">Progreso Medio</p>
              <p className="text-3xl text-indigo-600 dark:text-indigo-400 mt-2">{stats.avgProgress}%</p>
            </div>
            <div className="bg-indigo-100 dark:bg-indigo-900/40 p-3 rounded-lg">
              <ClipboardList className="w-6 h-6 text-indigo-600 dark:text-indigo-400" />
            </div>
          </div>
        </div>
      </div>

      {/* Onboarding Processes */}
      <div className="space-y-4">
        {onboardingProcesses.map((process) => (
          <div
            key={process.id}
            className="bg-white dark:bg-slate-800 rounded-xl border border-gray-200 dark:border-slate-700 overflow-hidden"
          >
            {/* Process Header */}
            <div
              className="p-6 cursor-pointer hover:bg-gray-50 dark:hover:bg-slate-900 transition-colors"
              onClick={() => setSelectedProcess(selectedProcess === process.id ? null : process.id)}
            >
              <div className="flex items-start justify-between">
                <div className="flex items-start gap-4 flex-1">
                  <div className="w-14 h-14 bg-gradient-to-br from-indigo-500 to-purple-500 rounded-full flex items-center justify-center text-white text-lg flex-shrink-0">
                    {process.avatar}
                  </div>
                  
                  <div className="flex-1">
                    <div className="flex items-center gap-3 mb-2">
                      <h3 className="text-gray-900 dark:text-white text-lg">{process.employee}</h3>
                      <span className={`inline-block px-3 py-1 rounded-full text-xs ${getStatusColor(process.status)}`}>
                        {getStatusLabel(process.status)}
                      </span>
                    </div>
                    
                    <div className="flex items-center gap-4 text-sm text-gray-500 dark:text-gray-400 mb-3">
                      <span>{process.position}</span>
                      <span>•</span>
                      <span>{process.department}</span>
                      <span>•</span>
                      <div className="flex items-center gap-1">
                        <Calendar className="w-4 h-4" />
                        <span>Inicio: {new Date(process.startDate).toLocaleDateString('es-ES')}</span>
                      </div>
                    </div>

                    {/* Progress Bar */}
                    <div>
                      <div className="flex items-center justify-between mb-2">
                        <span className="text-sm text-gray-600 dark:text-gray-400">Progreso</span>
                        <span className="text-sm text-indigo-600 dark:text-indigo-400">{process.progress}%</span>
                      </div>
                      <div className="w-full bg-gray-200 dark:bg-slate-700 rounded-full h-2">
                        <div
                          className="bg-indigo-600 h-2 rounded-full transition-all"
                          style={{ width: `${process.progress}%` }}
                        />
                      </div>
                    </div>
                  </div>
                </div>

                <div className="text-gray-400">
                  <svg
                    className={`w-6 h-6 transition-transform ${
                      selectedProcess === process.id ? 'rotate-180' : ''
                    }`}
                    fill="none"
                    stroke="currentColor"
                    viewBox="0 0 24 24"
                  >
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M19 9l-7 7-7-7" />
                  </svg>
                </div>
              </div>
            </div>

            {/* Tasks List (Expandable) */}
            {selectedProcess === process.id && (
              <div className="border-t border-gray-200 dark:border-slate-700 p-6 bg-gray-50 dark:bg-slate-900">
                <h4 className="text-gray-900 dark:text-white mb-4">Tareas de Onboarding</h4>
                <div className="space-y-3">
                  {process.tasks.map((task) => (
                    <div
                      key={task.id}
                      className={`flex items-start gap-3 p-4 rounded-lg border ${
                        task.completed
                          ? 'bg-green-50 dark:bg-green-900/10 border-green-200 dark:border-green-900/30'
                          : 'bg-white dark:bg-slate-800 border-gray-200 dark:border-slate-700'
                      }`}
                    >
                      <div className="flex-shrink-0 mt-0.5">
                        {task.completed ? (
                          <CheckCircle className="w-5 h-5 text-green-600 dark:text-green-400" />
                        ) : (
                          <Circle className="w-5 h-5 text-gray-400" />
                        )}
                      </div>
                      
                      <div className="flex-1">
                        <h5 className={`text-sm ${
                          task.completed
                            ? 'text-gray-500 dark:text-gray-400 line-through'
                            : 'text-gray-900 dark:text-white'
                        }`}>
                          {task.title}
                        </h5>
                        <p className="text-xs text-gray-500 dark:text-gray-400 mt-1">
                          {task.description}
                        </p>
                        {task.dueDate && !task.completed && (
                          <p className="text-xs text-orange-600 dark:text-orange-400 mt-1">
                            Vence: {new Date(task.dueDate).toLocaleDateString('es-ES')}
                          </p>
                        )}
                      </div>

                      {!task.completed && (
                        <button className="px-3 py-1 bg-indigo-600 hover:bg-indigo-700 text-white rounded text-xs transition-colors">
                          Marcar completa
                        </button>
                      )}
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}
