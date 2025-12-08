import { useState } from 'react';
import { ChevronLeft, ChevronRight, Plus, Users, MapPin, Clock, Calendar as CalendarIcon, AlertTriangle, CheckCircle, Search, Zap, TrendingUp, Sun, Moon, Sunset, MoreVertical, Copy, Trash2, Edit, Download, FileSpreadsheet, FileText, Repeat, CalendarRange, Bell, X } from 'lucide-react';
import { toast } from 'sonner';
import { DndProvider, useDrag, useDrop } from 'react-dnd';
import { HTML5Backend } from 'react-dnd-html5-backend';

// Tipos
interface Service {
  id: string;
  type: 'planificado' | 'spot';
  title: string;
  client: string;
  plant: string;
  date: string; // YYYY-MM-DD
  shift: 'dia' | 'noche' | 'spot';
  startTime: string;
  endTime: string;
  status: 'pending' | 'assigned' | 'completed';
  crew?: {
    supervisor: number;
    chofer: number;
    operarios: number;
    ayudantes: number;
  };
  assignedWorkers?: number;
  notes?: string;
}

interface RecurrentTemplate {
  id: string;
  name: string;
  client: string;
  plant: string;
  shift: 'dia' | 'noche' | 'spot';
  startTime: string;
  endTime: string;
  crew: {
    supervisor: number;
    chofer: number;
    operarios: number;
    ayudantes: number;
  };
  frequency: 'daily' | 'weekly' | 'monthly';
  daysOfWeek?: number[]; // 0=Lunes, 6=Domingo
  dayOfMonth?: number;
  until?: string;
}

interface DayAvailability {
  date: string;
  available: number;
  required: number;
  status: 'ok' | 'warning' | 'critical';
}

type ViewMode = 'month' | 'week';

// Mock data - Servicios de Enero 2025
const mockServices: Service[] = [
  {
    id: 's1',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-06',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's2',
    type: 'planificado',
    title: 'Instalación Eléctrica',
    client: 'Arauco',
    plant: 'Valdivia',
    date: '2025-01-06',
    shift: 'noche',
    startTime: '20:00',
    endTime: '05:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 0 },
    assignedWorkers: 4,
  },
  {
    id: 's3',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-07',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's4',
    type: 'spot',
    title: 'Reparación Urgente',
    client: 'CMPC',
    plant: 'Nacimiento',
    date: '2025-01-07',
    shift: 'spot',
    startTime: '14:00',
    endTime: '18:00',
    status: 'pending',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 0 },
    assignedWorkers: 0,
  },
  {
    id: 's5',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-08',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's6',
    type: 'planificado',
    title: 'Instalación Agua Potable',
    client: 'Arauco',
    plant: 'Valdivia',
    date: '2025-01-09',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 4, ayudantes: 2 },
    assignedWorkers: 8,
  },
  {
    id: 's7',
    type: 'planificado',
    title: 'Inspección de Seguridad',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-09',
    shift: 'noche',
    startTime: '20:00',
    endTime: '05:00',
    status: 'pending',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 0 },
    assignedWorkers: 0,
  },
  {
    id: 's8',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-10',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's9',
    type: 'planificado',
    title: 'Mantenimiento Preventivo',
    client: 'Arauco',
    plant: 'Constitución',
    date: '2025-01-13',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's10',
    type: 'planificado',
    title: 'Instalación Equipos',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-13',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'pending',
    crew: { supervisor: 1, chofer: 1, operarios: 4, ayudantes: 2 },
    assignedWorkers: 0,
  },
  {
    id: 's11',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-14',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's12',
    type: 'planificado',
    title: 'Reparación Sistema Agua',
    client: 'Arauco',
    plant: 'Valdivia',
    date: '2025-01-14',
    shift: 'noche',
    startTime: '20:00',
    endTime: '05:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 0 },
    assignedWorkers: 4,
  },
  {
    id: 's13',
    type: 'spot',
    title: 'Emergencia Eléctrica',
    client: 'CMPC',
    plant: 'Nacimiento',
    date: '2025-01-15',
    shift: 'spot',
    startTime: '10:00',
    endTime: '14:00',
    status: 'pending',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 0 },
    assignedWorkers: 0,
  },
  {
    id: 's14',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-15',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's15',
    type: 'planificado',
    title: 'Instalación Nueva Línea',
    client: 'Arauco',
    plant: 'Valdivia',
    date: '2025-01-16',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'pending',
    crew: { supervisor: 1, chofer: 1, operarios: 5, ayudantes: 2 },
    assignedWorkers: 0,
  },
  {
    id: 's16',
    type: 'planificado',
    title: 'Inspección Mensual',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-17',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 1 },
    assignedWorkers: 5,
  },
  {
    id: 's17',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-20',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's18',
    type: 'planificado',
    title: 'Instalación Eléctrica',
    client: 'Arauco',
    plant: 'Constitución',
    date: '2025-01-21',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'pending',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 0,
  },
  {
    id: 's19',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-22',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's20',
    type: 'planificado',
    title: 'Reparación Urgente',
    client: 'Arauco',
    plant: 'Valdivia',
    date: '2025-01-23',
    shift: 'noche',
    startTime: '20:00',
    endTime: '05:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 0 },
    assignedWorkers: 4,
  },
  {
    id: 's21',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-24',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's22',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-27',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's23',
    type: 'planificado',
    title: 'Instalación Equipos',
    client: 'Arauco',
    plant: 'Valdivia',
    date: '2025-01-28',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'pending',
    crew: { supervisor: 1, chofer: 1, operarios: 4, ayudantes: 2 },
    assignedWorkers: 0,
  },
  {
    id: 's24',
    type: 'planificado',
    title: 'Mantenimiento Planta Laja',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-29',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 3, ayudantes: 1 },
    assignedWorkers: 6,
  },
  {
    id: 's25',
    type: 'planificado',
    title: 'Inspección Final',
    client: 'CMPC',
    plant: 'Laja',
    date: '2025-01-31',
    shift: 'dia',
    startTime: '08:00',
    endTime: '17:00',
    status: 'assigned',
    crew: { supervisor: 1, chofer: 1, operarios: 2, ayudantes: 1 },
    assignedWorkers: 5,
  },
];

// Componente: Tarjeta de servicio arrastrable
interface ServiceCardProps {
  service: Service;
  onEdit: (service: Service) => void;
  onDelete: (id: string) => void;
  onDuplicate: (service: Service) => void;
}

const ServiceCard = ({ service, onEdit, onDelete, onDuplicate }: ServiceCardProps) => {
  const [showMenu, setShowMenu] = useState(false);
  
  const [{ isDragging }, drag] = useDrag({
    type: 'SERVICE',
    item: { id: service.id, currentDate: service.date },
    collect: (monitor) => ({
      isDragging: monitor.isDragging(),
    }),
  });

  const totalWorkers = service.crew 
    ? service.crew.supervisor + service.crew.chofer + service.crew.operarios + service.crew.ayudantes
    : 0;

  const isComplete = service.assignedWorkers === totalWorkers;
  const isPending = service.assignedWorkers === 0;

  return (
    <div
      ref={drag}
      className={`bg-[#0F172A] border rounded-card p-2 mb-2 cursor-move hover:border-[#14B8A6] transition-all group relative ${
        isDragging ? 'opacity-50' : ''
      } ${
        service.type === 'spot' 
          ? 'border-yellow-500/50 bg-yellow-900/10' 
          : service.status === 'completed'
          ? 'border-green-500/50 bg-green-900/10'
          : service.status === 'assigned'
          ? 'border-[#2563EB]/50'
          : 'border-slate-700'
      }`}
      style={{ opacity: isDragging ? 0.5 : 1 }}
    >
      {/* Menu */}
      <div className="absolute top-1 right-1 opacity-0 group-hover:opacity-100 transition-opacity z-10">
        <button
          onClick={() => setShowMenu(!showMenu)}
          className="p-1 rounded hover:bg-slate-700 text-gray-400"
        >
          <MoreVertical className="w-3 h-3" />
        </button>
        {showMenu && (
          <div className="absolute right-0 mt-1 bg-[#1E293B] border border-slate-700 rounded-card shadow-barca-2 py-1 z-20 whitespace-nowrap">
            <button
              onClick={() => {
                onEdit(service);
                setShowMenu(false);
              }}
              className="w-full px-3 py-1.5 text-left text-xs text-gray-300 hover:bg-slate-700 flex items-center gap-2"
            >
              <Edit className="w-3 h-3" />
              Editar
            </button>
            <button
              onClick={() => {
                onDuplicate(service);
                setShowMenu(false);
              }}
              className="w-full px-3 py-1.5 text-left text-xs text-gray-300 hover:bg-slate-700 flex items-center gap-2"
            >
              <Copy className="w-3 h-3" />
              Duplicar
            </button>
            <button
              onClick={() => {
                onDelete(service.id);
                setShowMenu(false);
              }}
              className="w-full px-3 py-1.5 text-left text-xs text-red-400 hover:bg-slate-700 flex items-center gap-2"
            >
              <Trash2 className="w-3 h-3" />
              Eliminar
            </button>
          </div>
        )}
      </div>

      {/* Hora y turno */}
      <div className="flex items-center gap-1 mb-1">
        {service.shift === 'dia' ? (
          <Sun className="w-3 h-3 text-yellow-400" />
        ) : service.shift === 'noche' ? (
          <Moon className="w-3 h-3 text-blue-400" />
        ) : (
          <Sunset className="w-3 h-3 text-orange-400" />
        )}
        <span className="text-xs text-gray-400">{service.startTime}</span>
        {service.type === 'spot' && (
          <span className="ml-auto text-xs bg-yellow-500/20 text-yellow-400 px-1.5 py-0.5 rounded">
            SPOT
          </span>
        )}
      </div>

      {/* Título */}
      <p className="text-white text-xs mb-1 line-clamp-1">{service.title}</p>

      {/* Cliente y planta */}
      <div className="flex items-center gap-1 mb-2">
        <MapPin className="w-3 h-3 text-gray-500" />
        <span className="text-xs text-gray-400 truncate">
          {service.client} • {service.plant}
        </span>
      </div>

      {/* Personal */}
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-1">
          <Users className="w-3 h-3 text-gray-500" />
          <span className="text-xs text-gray-400">
            {service.assignedWorkers || 0}/{totalWorkers}
          </span>
        </div>
        {isPending ? (
          <AlertTriangle className="w-3 h-3 text-red-400" />
        ) : isComplete ? (
          <CheckCircle className="w-3 h-3 text-green-400" />
        ) : (
          <Clock className="w-3 h-3 text-yellow-400" />
        )}
      </div>
    </div>
  );
};

// Componente: Celda de día (drop zone)
interface DayCellProps {
  date: string;
  services: Service[];
  isToday: boolean;
  isCurrentMonth: boolean;
  availability: DayAvailability;
  onDrop: (serviceId: string, newDate: string) => void;
  onAddService: (date: string) => void;
  onEditService: (service: Service) => void;
  onDeleteService: (id: string) => void;
  onDuplicateService: (service: Service) => void;
}

const DayCell = ({ 
  date, 
  services, 
  isToday, 
  isCurrentMonth,
  availability,
  onDrop,
  onAddService,
  onEditService,
  onDeleteService,
  onDuplicateService
}: DayCellProps) => {
  const [{ isOver }, drop] = useDrop({
    accept: 'SERVICE',
    drop: (item: { id: string; currentDate: string }) => {
      if (item.currentDate !== date) {
        onDrop(item.id, date);
      }
    },
    collect: (monitor) => ({
      isOver: monitor.isOver(),
    }),
  });

  const dayNumber = new Date(date).getDate();
  const totalRequired = services.reduce((sum, s) => {
    return sum + (s.crew ? s.crew.supervisor + s.crew.chofer + s.crew.operarios + s.crew.ayudantes : 0);
  }, 0);

  return (
    <div
      ref={drop}
      className={`min-h-[120px] border border-slate-700 p-2 transition-all ${
        !isCurrentMonth ? 'bg-slate-900/50' : 'bg-[#1E293B]'
      } ${
        isOver ? 'border-[#14B8A6] bg-[#14B8A6]/10' : ''
      } ${
        isToday ? 'ring-2 ring-[#14B8A6]' : ''
      }`}
    >
      {/* Header del día */}
      <div className="flex items-center justify-between mb-2">
        <span className={`text-sm ${
          isToday ? 'text-[#14B8A6]' : !isCurrentMonth ? 'text-gray-600' : 'text-gray-400'
        }`}>
          {dayNumber}
        </span>
        
        {/* Indicador de disponibilidad */}
        {isCurrentMonth && totalRequired > 0 && (
          <div className={`w-2 h-2 rounded-full ${
            availability.status === 'ok' ? 'bg-green-500' :
            availability.status === 'warning' ? 'bg-yellow-500' :
            'bg-red-500'
          }`} title={`${availability.available}/${availability.required} disponibles`} />
        )}
      </div>

      {/* Servicios */}
      <div className="space-y-1">
        {services.map((service) => (
          <ServiceCard
            key={service.id}
            service={service}
            onEdit={onEditService}
            onDelete={onDeleteService}
            onDuplicate={onDuplicateService}
          />
        ))}
      </div>

      {/* Botón agregar */}
      {isCurrentMonth && (
        <button
          onClick={() => onAddService(date)}
          className="w-full mt-2 py-1 border border-dashed border-slate-600 rounded text-gray-500 hover:border-[#14B8A6] hover:text-[#14B8A6] transition-all text-xs flex items-center justify-center gap-1 opacity-0 hover:opacity-100"
        >
          <Plus className="w-3 h-3" />
          Agregar
        </button>
      )}
    </div>
  );
};

// Componente Principal
export default function MonthlyPlanningEnhanced() {
  const [currentDate, setCurrentDate] = useState(new Date(2025, 0, 1));
  const [services, setServices] = useState<Service[]>(mockServices);
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [showTemplateModal, setShowTemplateModal] = useState(false);
  const [showNotifications, setShowNotifications] = useState(true);
  const [selectedDate, setSelectedDate] = useState<string>('');
  const [editingService, setEditingService] = useState<Service | null>(null);
  const [showSidebar, setShowSidebar] = useState(true);
  const [viewMode, setViewMode] = useState<ViewMode>('month');
  
  // Filtros
  const [filterClient, setFilterClient] = useState<string>('todos');
  const [filterStatus, setFilterStatus] = useState<string>('todos');
  const [searchQuery, setSearchQuery] = useState('');

  // Form state
  const [formData, setFormData] = useState({
    title: '',
    type: 'planificado' as 'planificado' | 'spot',
    client: 'CMPC',
    plant: 'Laja',
    shift: 'dia' as 'dia' | 'noche' | 'spot',
    startTime: '08:00',
    endTime: '17:00',
    supervisor: 1,
    chofer: 1,
    operarios: 3,
    ayudantes: 1,
    notes: '',
  });

  // Template form state
  const [templateData, setTemplateData] = useState({
    name: '',
    client: 'CMPC',
    plant: 'Laja',
    shift: 'dia' as 'dia' | 'noche' | 'spot',
    startTime: '08:00',
    endTime: '17:00',
    supervisor: 1,
    chofer: 1,
    operarios: 3,
    ayudantes: 1,
    frequency: 'weekly' as 'daily' | 'weekly' | 'monthly',
    daysOfWeek: [0], // Lunes
    until: '',
  });

  // Obtener días del mes
  const getDaysInMonth = (date: Date) => {
    const year = date.getFullYear();
    const month = date.getMonth();
    const firstDay = new Date(year, month, 1);
    const lastDay = new Date(year, month + 1, 0);
    const daysInMonth = lastDay.getDate();
    const startingDayOfWeek = firstDay.getDay();
    const adjustedStartDay = startingDayOfWeek === 0 ? 6 : startingDayOfWeek - 1;

    const days: string[] = [];
    const prevMonthLastDay = new Date(year, month, 0).getDate();
    for (let i = adjustedStartDay - 1; i >= 0; i--) {
      const prevMonth = month === 0 ? 11 : month - 1;
      const prevYear = month === 0 ? year - 1 : year;
      days.push(`${prevYear}-${String(prevMonth + 1).padStart(2, '0')}-${String(prevMonthLastDay - i).padStart(2, '0')}`);
    }

    for (let day = 1; day <= daysInMonth; day++) {
      days.push(`${year}-${String(month + 1).padStart(2, '0')}-${String(day).padStart(2, '0')}`);
    }

    const remainingDays = 7 - (days.length % 7);
    if (remainingDays < 7) {
      const nextMonth = month === 11 ? 0 : month + 1;
      const nextYear = month === 11 ? year + 1 : year;
      for (let day = 1; day <= remainingDays; day++) {
        days.push(`${nextYear}-${String(nextMonth + 1).padStart(2, '0')}-${String(day).padStart(2, '0')}`);
      }
    }

    return days;
  };

  const days = getDaysInMonth(currentDate);
  const today = new Date().toISOString().split('T')[0];

  // Navegación
  const goToPreviousMonth = () => {
    setCurrentDate(new Date(currentDate.getFullYear(), currentDate.getMonth() - 1, 1));
  };

  const goToNextMonth = () => {
    setCurrentDate(new Date(currentDate.getFullYear(), currentDate.getMonth() + 1, 1));
  };

  const goToToday = () => {
    setCurrentDate(new Date());
  };

  // Filtros
  const filteredServices = services.filter((service) => {
    const matchesClient = filterClient === 'todos' || service.client === filterClient;
    const matchesStatus = filterStatus === 'todos' || service.status === filterStatus;
    const matchesSearch = searchQuery === '' || 
      service.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
      service.plant.toLowerCase().includes(searchQuery.toLowerCase());
    
    return matchesClient && matchesStatus && matchesSearch;
  });

  const getAvailabilityForDay = (date: string): DayAvailability => {
    const dayServices = filteredServices.filter(s => s.date === date);
    const required = dayServices.reduce((sum, s) => 
      sum + (s.crew ? s.crew.supervisor + s.crew.chofer + s.crew.operarios + s.crew.ayudantes : 0)
    , 0);
    
    const available = 20;
    const status = required === 0 ? 'ok' : 
                  required <= available * 0.7 ? 'ok' :
                  required <= available ? 'warning' : 'critical';

    return { date, available, required, status };
  };

  // Handlers
  const handleDropService = (serviceId: string, newDate: string) => {
    setServices(prev => prev.map(s => 
      s.id === serviceId ? { ...s, date: newDate } : s
    ));
    toast.success('Servicio movido', {
      description: `Actualizado a ${new Date(newDate).toLocaleDateString('es-ES')}`,
    });
  };

  const handleAddService = (date: string) => {
    setSelectedDate(date);
    setEditingService(null);
    setFormData({
      title: '',
      type: 'planificado',
      client: 'CMPC',
      plant: 'Laja',
      shift: 'dia',
      startTime: '08:00',
      endTime: '17:00',
      supervisor: 1,
      chofer: 1,
      operarios: 3,
      ayudantes: 1,
      notes: '',
    });
    setShowCreateModal(true);
  };

  const handleEditService = (service: Service) => {
    setEditingService(service);
    setSelectedDate(service.date);
    setFormData({
      title: service.title,
      type: service.type,
      client: service.client,
      plant: service.plant,
      shift: service.shift,
      startTime: service.startTime,
      endTime: service.endTime,
      supervisor: service.crew?.supervisor || 1,
      chofer: service.crew?.chofer || 1,
      operarios: service.crew?.operarios || 3,
      ayudantes: service.crew?.ayudantes || 1,
      notes: service.notes || '',
    });
    setShowCreateModal(true);
  };

  const handleDeleteService = (id: string) => {
    setServices(prev => prev.filter(s => s.id !== id));
    toast.success('Servicio eliminado');
  };

  const handleDuplicateService = (service: Service) => {
    const newService = {
      ...service,
      id: `s${Date.now()}`,
      status: 'pending' as const,
      assignedWorkers: 0,
    };
    setServices(prev => [...prev, newService]);
    toast.success('Servicio duplicado');
  };

  const handleSaveService = () => {
    if (!formData.title.trim()) {
      toast.error('El título es obligatorio');
      return;
    }

    if (editingService) {
      setServices(prev => prev.map(s => 
        s.id === editingService.id ? {
          ...s,
          ...formData,
          crew: {
            supervisor: formData.supervisor,
            chofer: formData.chofer,
            operarios: formData.operarios,
            ayudantes: formData.ayudantes,
          }
        } : s
      ));
      toast.success('Servicio actualizado');
    } else {
      const newService: Service = {
        id: `s${Date.now()}`,
        title: formData.title,
        type: formData.type,
        client: formData.client,
        plant: formData.plant,
        date: selectedDate,
        shift: formData.shift,
        startTime: formData.startTime,
        endTime: formData.endTime,
        status: 'pending',
        crew: {
          supervisor: formData.supervisor,
          chofer: formData.chofer,
          operarios: formData.operarios,
          ayudantes: formData.ayudantes,
        },
        assignedWorkers: 0,
        notes: formData.notes,
      };
      setServices(prev => [...prev, newService]);
      toast.success('Servicio creado');
    }
    setShowCreateModal(false);
  };

  const handleCreateTemplate = () => {
    if (!templateData.name.trim()) {
      toast.error('El nombre de la plantilla es obligatorio');
      return;
    }

    if (!templateData.until) {
      toast.error('La fecha de finalización es obligatoria');
      return;
    }

    // Generar servicios basados en la plantilla
    const startDate = new Date(currentDate);
    const endDate = new Date(templateData.until);
    const generatedServices: Service[] = [];

    let currentDateTemp = new Date(startDate);
    while (currentDateTemp <= endDate) {
      let shouldCreate = false;

      if (templateData.frequency === 'daily') {
        shouldCreate = true;
      } else if (templateData.frequency === 'weekly') {
        const dayOfWeek = currentDateTemp.getDay();
        const adjustedDay = dayOfWeek === 0 ? 6 : dayOfWeek - 1;
        shouldCreate = templateData.daysOfWeek.includes(adjustedDay);
      }

      if (shouldCreate) {
        const dateStr = currentDateTemp.toISOString().split('T')[0];
        const newService: Service = {
          id: `s${Date.now()}-${dateStr}`,
          title: templateData.name,
          type: 'planificado',
          client: templateData.client,
          plant: templateData.plant,
          date: dateStr,
          shift: templateData.shift,
          startTime: templateData.startTime,
          endTime: templateData.endTime,
          status: 'pending',
          crew: {
            supervisor: templateData.supervisor,
            chofer: templateData.chofer,
            operarios: templateData.operarios,
            ayudantes: templateData.ayudantes,
          },
          assignedWorkers: 0,
        };
        generatedServices.push(newService);
      }

      currentDateTemp.setDate(currentDateTemp.getDate() + 1);
    }

    setServices(prev => [...prev, ...generatedServices]);
    toast.success(`${generatedServices.length} servicios creados desde plantilla`);
    setShowTemplateModal(false);
  };

  // Exportar funciones
  const exportToExcel = () => {
    const csvData = [
      ['Fecha', 'Cliente', 'Planta', 'Servicio', 'Turno', 'Hora Inicio', 'Hora Fin', 'Estado', 'Personal Requerido', 'Personal Asignado'],
      ...filteredServices.map(s => [
        s.date,
        s.client,
        s.plant,
        s.title,
        s.shift === 'dia' ? 'Día' : s.shift === 'noche' ? 'Noche' : 'SPOT',
        s.startTime,
        s.endTime,
        s.status === 'pending' ? 'Pendiente' : s.status === 'assigned' ? 'Asignado' : 'Completado',
        (s.crew?.supervisor || 0) + (s.crew?.chofer || 0) + (s.crew?.operarios || 0) + (s.crew?.ayudantes || 0),
        s.assignedWorkers || 0,
      ])
    ];

    const csv = csvData.map(row => row.join(',')).join('\n');
    const blob = new Blob([csv], { type: 'text/csv' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `planificacion-${currentDate.toISOString().slice(0, 7)}.csv`;
    a.click();
    toast.success('Exportado a Excel');
  };

  const exportToPDF = () => {
    toast.success('Generando PDF...', {
      description: 'Esto puede tardar unos segundos'
    });
    setTimeout(() => {
      toast.success('PDF generado correctamente');
    }, 2000);
  };

  const copyPreviousMonth = () => {
    const prevMonth = new Date(currentDate.getFullYear(), currentDate.getMonth() - 1, 1);
    const prevMonthStr = prevMonth.toISOString().slice(0, 7);
    const currentMonthStr = currentDate.toISOString().slice(0, 7);
    
    const prevMonthServices = services.filter(s => s.date.startsWith(prevMonthStr));
    const copiedServices = prevMonthServices.map(s => {
      const day = parseInt(s.date.split('-')[2]);
      const newDate = `${currentMonthStr}-${String(day).padStart(2, '0')}`;
      return {
        ...s,
        id: `s${Date.now()}-${newDate}`,
        date: newDate,
        status: 'pending' as const,
        assignedWorkers: 0,
      };
    });

    setServices(prev => [...prev, ...copiedServices]);
    toast.success(`${copiedServices.length} servicios copiados del mes anterior`);
  };

  // Stats
  const monthStats = {
    total: filteredServices.filter(s => s.date.startsWith(currentDate.toISOString().slice(0, 7))).length,
    pending: filteredServices.filter(s => s.status === 'pending' && s.date.startsWith(currentDate.toISOString().slice(0, 7))).length,
    assigned: filteredServices.filter(s => s.status === 'assigned' && s.date.startsWith(currentDate.toISOString().slice(0, 7))).length,
    completed: filteredServices.filter(s => s.status === 'completed' && s.date.startsWith(currentDate.toISOString().slice(0, 7))).length,
  };

  return (
    <DndProvider backend={HTML5Backend}>
      <div className="min-h-screen bg-[#0A0F1E] p-6">
        {/* Notificaciones flotantes */}
        {showNotifications && (
          <div className="fixed top-20 right-6 z-50 max-w-sm space-y-2">
            <div className="bg-red-900/90 border border-red-500/50 rounded-card p-4 shadow-barca-2 backdrop-blur">
              <div className="flex items-start justify-between gap-2 mb-2">
                <div className="flex items-center gap-2">
                  <Bell className="w-4 h-4 text-red-400 animate-pulse" />
                  <p className="text-red-400 text-sm">⚠️ Alerta Crítica</p>
                </div>
                <button onClick={() => setShowNotifications(false)}>
                  <X className="w-4 h-4 text-gray-400" />
                </button>
              </div>
              <p className="text-white text-sm mb-1">16 Enero - Falta personal</p>
              <p className="text-gray-300 text-xs">Servicio sin cuadrilla asignada</p>
            </div>
            
            <div className="bg-yellow-900/90 border border-yellow-500/50 rounded-card p-4 shadow-barca-2 backdrop-blur">
              <div className="flex items-start gap-2">
                <AlertTriangle className="w-4 h-4 text-yellow-400 flex-shrink-0 mt-0.5" />
                <div>
                  <p className="text-yellow-400 text-sm mb-1">3 servicios pendientes</p>
                  <p className="text-gray-300 text-xs">Requieren asignación de personal</p>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* Header */}
        <div className="mb-6">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h1 className="text-white text-2xl mb-1">Planificación Mensual</h1>
              <p className="text-gray-400 text-sm">Vista completa de servicios y cuadrillas</p>
            </div>
            
            <div className="flex items-center gap-2">
              {/* Botón Plantilla */}
              <button
                onClick={() => setShowTemplateModal(true)}
                className="px-4 py-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white rounded-button transition-all shadow-barca-2 flex items-center gap-2"
              >
                <Repeat className="w-4 h-4" />
                Plantilla Recurrente
              </button>

              {/* Botón Nuevo Servicio */}
              <button
                onClick={() => {
                  setShowCreateModal(true);
                  setSelectedDate(today);
                }}
                className="px-4 py-2 bg-gradient-to-r from-[#14B8A6] to-[#2563EB] hover:from-[#0F766E] hover:to-[#1E40AF] text-white rounded-button transition-all shadow-barca-2 flex items-center gap-2"
              >
                <Plus className="w-4 h-4" />
                Nuevo Servicio
              </button>
            </div>
          </div>

          {/* Stats Cards */}
          <div className="grid grid-cols-4 gap-4 mb-6">
            <div className="bg-[#1E293B] border border-slate-700 rounded-card p-4">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-gray-400 text-xs mb-1">Total Servicios</p>
                  <p className="text-white text-2xl">{monthStats.total}</p>
                </div>
                <CalendarIcon className="w-8 h-8 text-[#14B8A6]" />
              </div>
            </div>
            <div className="bg-[#1E293B] border border-slate-700 rounded-card p-4">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-gray-400 text-xs mb-1">Asignados</p>
                  <p className="text-white text-2xl">{monthStats.assigned}</p>
                </div>
                <CheckCircle className="w-8 h-8 text-green-500" />
              </div>
            </div>
            <div className="bg-[#1E293B] border border-slate-700 rounded-card p-4">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-gray-400 text-xs mb-1">Pendientes</p>
                  <p className="text-white text-2xl">{monthStats.pending}</p>
                </div>
                <AlertTriangle className="w-8 h-8 text-yellow-500" />
              </div>
            </div>
            <div className="bg-[#1E293B] border border-slate-700 rounded-card p-4">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-gray-400 text-xs mb-1">Completados</p>
                  <p className="text-white text-2xl">{monthStats.completed}</p>
                </div>
                <TrendingUp className="w-8 h-8 text-[#2563EB]" />
              </div>
            </div>
          </div>

          {/* Controles y Filtros */}
          <div className="bg-[#1E293B] border border-slate-700 rounded-card p-4">
            <div className="flex items-center gap-4 flex-wrap">
              {/* Navegación de mes */}
              <div className="flex items-center gap-2">
                <button
                  onClick={goToPreviousMonth}
                  className="p-2 hover:bg-slate-700 rounded-button transition-colors text-gray-400"
                >
                  <ChevronLeft className="w-5 h-5" />
                </button>
                <div className="min-w-[200px] text-center">
                  <h2 className="text-white text-lg capitalize">
                    {currentDate.toLocaleDateString('es-ES', { month: 'long', year: 'numeric' })}
                  </h2>
                </div>
                <button
                  onClick={goToNextMonth}
                  className="p-2 hover:bg-slate-700 rounded-button transition-colors text-gray-400"
                >
                  <ChevronRight className="w-5 h-5" />
                </button>
                <button
                  onClick={goToToday}
                  className="px-3 py-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white rounded-button transition-colors text-sm"
                >
                  Hoy
                </button>
              </div>

              <div className="h-8 w-px bg-slate-700" />

              {/* Vista Mensual/Semanal */}
              <div className="flex items-center gap-1 bg-[#0F172A] rounded-button p-1">
                <button
                  onClick={() => setViewMode('month')}
                  className={`px-3 py-1.5 rounded text-sm transition-colors ${
                    viewMode === 'month' 
                      ? 'bg-[#14B8A6] text-white' 
                      : 'text-gray-400 hover:text-white'
                  }`}
                >
                  Mensual
                </button>
                <button
                  onClick={() => setViewMode('week')}
                  className={`px-3 py-1.5 rounded text-sm transition-colors ${
                    viewMode === 'week' 
                      ? 'bg-[#14B8A6] text-white' 
                      : 'text-gray-400 hover:text-white'
                  }`}
                >
                  Semanal
                </button>
              </div>

              <div className="h-8 w-px bg-slate-700" />

              {/* Búsqueda */}
              <div className="relative flex-1 max-w-xs">
                <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
                <input
                  type="text"
                  value={searchQuery}
                  onChange={(e) => setSearchQuery(e.target.value)}
                  placeholder="Buscar servicio..."
                  className="w-full pl-10 pr-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white text-sm focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                />
              </div>

              {/* Filtros */}
              <select
                value={filterClient}
                onChange={(e) => setFilterClient(e.target.value)}
                className="px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white text-sm focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
              >
                <option value="todos">Todos los clientes</option>
                <option value="CMPC">CMPC</option>
                <option value="Arauco">Arauco</option>
              </select>

              <select
                value={filterStatus}
                onChange={(e) => setFilterStatus(e.target.value)}
                className="px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white text-sm focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
              >
                <option value="todos">Todos los estados</option>
                <option value="pending">Pendientes</option>
                <option value="assigned">Asignados</option>
                <option value="completed">Completados</option>
              </select>

              <div className="h-8 w-px bg-slate-700" />

              {/* Exportar */}
              <button
                onClick={exportToExcel}
                className="p-2 hover:bg-slate-700 rounded-button transition-colors text-gray-400 flex items-center gap-2"
                title="Exportar a Excel"
              >
                <FileSpreadsheet className="w-5 h-5" />
              </button>

              <button
                onClick={exportToPDF}
                className="p-2 hover:bg-slate-700 rounded-button transition-colors text-gray-400 flex items-center gap-2"
                title="Exportar a PDF"
              >
                <FileText className="w-5 h-5" />
              </button>

              <button
                onClick={() => setShowSidebar(!showSidebar)}
                className={`p-2 rounded-button transition-colors ${
                  showSidebar ? 'bg-[#14B8A6] text-white' : 'hover:bg-slate-700 text-gray-400'
                }`}
              >
                <Users className="w-5 h-5" />
              </button>
            </div>
          </div>
        </div>

        {/* Layout: Calendario + Sidebar */}
        <div className="flex gap-6">
          {/* Calendario */}
          <div className="flex-1">
            <div className="bg-[#1E293B] border border-slate-700 rounded-card overflow-hidden">
              {/* Días de la semana */}
              <div className="grid grid-cols-7 border-b border-slate-700">
                {['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'].map((day) => (
                  <div key={day} className="p-3 text-center text-gray-400 text-sm border-r border-slate-700 last:border-r-0">
                    {day}
                  </div>
                ))}
              </div>

              {/* Grid de días */}
              <div className="grid grid-cols-7">
                {days.map((date) => {
                  const dayServices = filteredServices.filter(s => s.date === date);
                  const isToday = date === today;
                  const isCurrentMonth = date.startsWith(currentDate.toISOString().slice(0, 7));
                  const availability = getAvailabilityForDay(date);

                  return (
                    <DayCell
                      key={date}
                      date={date}
                      services={dayServices}
                      isToday={isToday}
                      isCurrentMonth={isCurrentMonth}
                      availability={availability}
                      onDrop={handleDropService}
                      onAddService={handleAddService}
                      onEditService={handleEditService}
                      onDeleteService={handleDeleteService}
                      onDuplicateService={handleDuplicateService}
                    />
                  );
                })}
              </div>
            </div>

            {/* Leyenda */}
            <div className="mt-4 flex items-center gap-6 text-xs text-gray-400">
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 rounded-full bg-green-500" />
                <span>Personal suficiente</span>
              </div>
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 rounded-full bg-yellow-500" />
                <span>Personal justo</span>
              </div>
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 rounded-full bg-red-500" />
                <span>Falta personal</span>
              </div>
              <div className="flex items-center gap-2">
                <Sun className="w-3 h-3 text-yellow-400" />
                <span>Turno Día</span>
              </div>
              <div className="flex items-center gap-2">
                <Moon className="w-3 h-3 text-blue-400" />
                <span>Turno Noche</span>
              </div>
              <div className="flex items-center gap-2">
                <Sunset className="w-3 h-3 text-orange-400" />
                <span>SPOT</span>
              </div>
            </div>
          </div>

          {/* Sidebar: Panel de Disponibilidad */}
          {showSidebar && (
            <div className="w-80 bg-[#1E293B] border border-slate-700 rounded-card p-4">
              <h3 className="text-white mb-4 flex items-center gap-2">
                <Users className="w-5 h-5" />
                Panel de Disponibilidad
              </h3>

              {/* Resumen rápido */}
              <div className="space-y-3 mb-6">
                <div className="bg-[#0F172A] border border-slate-700 rounded-card p-3">
                  <p className="text-gray-400 text-xs mb-1">Personal Total</p>
                  <p className="text-white text-xl">20</p>
                </div>
                <div className="bg-[#0F172A] border border-slate-700 rounded-card p-3">
                  <p className="text-gray-400 text-xs mb-1">Disponibles Hoy</p>
                  <p className="text-green-400 text-xl">14</p>
                </div>
                <div className="bg-[#0F172A] border border-slate-700 rounded-card p-3">
                  <p className="text-gray-400 text-xs mb-1">Asignados Hoy</p>
                  <p className="text-yellow-400 text-xl">6</p>
                </div>
              </div>

              {/* Alertas */}
              <div className="space-y-2 mb-6">
                <h4 className="text-gray-400 text-sm mb-2">⚠️ Alertas Críticas</h4>
                
                <div className="bg-red-900/20 border border-red-500/30 rounded-card p-3">
                  <div className="flex items-start gap-2">
                    <AlertTriangle className="w-4 h-4 text-red-400 flex-shrink-0 mt-0.5" />
                    <div>
                      <p className="text-red-400 text-xs mb-1">16 Enero</p>
                      <p className="text-gray-300 text-xs">Servicio sin personal asignado</p>
                    </div>
                  </div>
                </div>

                <div className="bg-yellow-900/20 border border-yellow-500/30 rounded-card p-3">
                  <div className="flex items-start gap-2">
                    <Clock className="w-4 h-4 text-yellow-400 flex-shrink-0 mt-0.5" />
                    <div>
                      <p className="text-yellow-400 text-xs mb-1">13 Enero</p>
                      <p className="text-gray-300 text-xs">Personal justo (8/8 asignados)</p>
                    </div>
                  </div>
                </div>

                <div className="bg-yellow-900/20 border border-yellow-500/30 rounded-card p-3">
                  <div className="flex items-start gap-2">
                    <AlertTriangle className="w-4 h-4 text-yellow-400 flex-shrink-0 mt-0.5" />
                    <div>
                      <p className="text-yellow-400 text-xs mb-1">Ricardo Silva</p>
                      <p className="text-gray-300 text-xs">43h esta semana (cerca del límite)</p>
                    </div>
                  </div>
                </div>
              </div>

              {/* Acciones rápidas */}
              <div className="space-y-2">
                <button 
                  onClick={() => toast.success('Auto-llenado iniciado')}
                  className="w-full py-2 bg-[#14B8A6] hover:bg-[#0F766E] text-white rounded-button transition-colors text-sm flex items-center justify-center gap-2"
                >
                  <Zap className="w-4 h-4" />
                  Auto-llenar Mes
                </button>
                <button 
                  onClick={copyPreviousMonth}
                  className="w-full py-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white rounded-button transition-colors text-sm flex items-center justify-center gap-2"
                >
                  <Copy className="w-4 h-4" />
                  Copiar Mes Anterior
                </button>
              </div>
            </div>
          )}
        </div>

        {/* Modal: Crear/Editar Servicio COMPLETO */}
        {showCreateModal && (
          <div className="fixed inset-0 bg-black/70 flex items-center justify-center z-50 p-4">
            <div className="bg-[#1E293B] border border-slate-700 rounded-card p-6 max-w-2xl w-full max-h-[90vh] overflow-y-auto">
              <h3 className="text-white text-xl mb-4">
                {editingService ? 'Editar Servicio' : 'Nuevo Servicio'}
              </h3>
              
              <div className="space-y-4">
                {/* Fecha */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Fecha del servicio</label>
                  <input
                    type="date"
                    value={selectedDate}
                    onChange={(e) => setSelectedDate(e.target.value)}
                    className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                  />
                </div>

                {/* Título */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Título del servicio *</label>
                  <input
                    type="text"
                    value={formData.title}
                    onChange={(e) => setFormData({ ...formData, title: e.target.value })}
                    placeholder="Ej: Mantenimiento Planta Laja"
                    className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                  />
                </div>

                {/* Tipo */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Tipo de servicio</label>
                  <div className="flex gap-4">
                    <label className="flex items-center gap-2">
                      <input
                        type="radio"
                        checked={formData.type === 'planificado'}
                        onChange={() => setFormData({ ...formData, type: 'planificado' })}
                        className="text-[#14B8A6]"
                      />
                      <span className="text-white">Planificado</span>
                    </label>
                    <label className="flex items-center gap-2">
                      <input
                        type="radio"
                        checked={formData.type === 'spot'}
                        onChange={() => setFormData({ ...formData, type: 'spot' })}
                        className="text-[#14B8A6]"
                      />
                      <span className="text-white">SPOT</span>
                    </label>
                  </div>
                </div>

                {/* Cliente y Planta */}
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <label className="block text-gray-400 text-sm mb-2">Cliente</label>
                    <select
                      value={formData.client}
                      onChange={(e) => setFormData({ ...formData, client: e.target.value })}
                      className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    >
                      <option value="CMPC">CMPC</option>
                      <option value="Arauco">Arauco</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-gray-400 text-sm mb-2">Planta</label>
                    <select
                      value={formData.plant}
                      onChange={(e) => setFormData({ ...formData, plant: e.target.value })}
                      className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    >
                      <option value="Laja">Laja</option>
                      <option value="Valdivia">Valdivia</option>
                      <option value="Constitución">Constitución</option>
                      <option value="Nacimiento">Nacimiento</option>
                    </select>
                  </div>
                </div>

                {/* Turno */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Turno</label>
                  <div className="flex gap-4">
                    <label className="flex items-center gap-2">
                      <input
                        type="radio"
                        checked={formData.shift === 'dia'}
                        onChange={() => setFormData({ ...formData, shift: 'dia', startTime: '08:00', endTime: '17:00' })}
                        className="text-[#14B8A6]"
                      />
                      <Sun className="w-4 h-4 text-yellow-400" />
                      <span className="text-white">Día (08:00)</span>
                    </label>
                    <label className="flex items-center gap-2">
                      <input
                        type="radio"
                        checked={formData.shift === 'noche'}
                        onChange={() => setFormData({ ...formData, shift: 'noche', startTime: '20:00', endTime: '05:00' })}
                        className="text-[#14B8A6]"
                      />
                      <Moon className="w-4 h-4 text-blue-400" />
                      <span className="text-white">Noche (20:00)</span>
                    </label>
                    <label className="flex items-center gap-2">
                      <input
                        type="radio"
                        checked={formData.shift === 'spot'}
                        onChange={() => setFormData({ ...formData, shift: 'spot' })}
                        className="text-[#14B8A6]"
                      />
                      <Sunset className="w-4 h-4 text-orange-400" />
                      <span className="text-white">SPOT (manual)</span>
                    </label>
                  </div>
                </div>

                {/* Horario */}
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <label className="block text-gray-400 text-sm mb-2">Hora inicio</label>
                    <input
                      type="time"
                      value={formData.startTime}
                      onChange={(e) => setFormData({ ...formData, startTime: e.target.value })}
                      className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    />
                  </div>
                  <div>
                    <label className="block text-gray-400 text-sm mb-2">Hora fin</label>
                    <input
                      type="time"
                      value={formData.endTime}
                      onChange={(e) => setFormData({ ...formData, endTime: e.target.value })}
                      className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    />
                  </div>
                </div>

                {/* Cuadrilla */}
                <div>
                  <label className="block text-gray-400 text-sm mb-3">Cuadrilla requerida</label>
                  <div className="grid grid-cols-4 gap-4">
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Supervisor</label>
                      <input
                        type="number"
                        min="0"
                        value={formData.supervisor}
                        onChange={(e) => setFormData({ ...formData, supervisor: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Chofer</label>
                      <input
                        type="number"
                        min="0"
                        value={formData.chofer}
                        onChange={(e) => setFormData({ ...formData, chofer: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Operarios</label>
                      <input
                        type="number"
                        min="0"
                        value={formData.operarios}
                        onChange={(e) => setFormData({ ...formData, operarios: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Ayudantes</label>
                      <input
                        type="number"
                        min="0"
                        value={formData.ayudantes}
                        onChange={(e) => setFormData({ ...formData, ayudantes: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                  </div>
                  <p className="text-gray-400 text-xs mt-2">
                    Total: {formData.supervisor + formData.chofer + formData.operarios + formData.ayudantes} trabajadores
                  </p>
                </div>

                {/* Notas */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Notas adicionales</label>
                  <textarea
                    value={formData.notes}
                    onChange={(e) => setFormData({ ...formData, notes: e.target.value })}
                    placeholder="Información adicional sobre el servicio..."
                    rows={3}
                    className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                  />
                </div>
              </div>

              <div className="flex gap-3 mt-6">
                <button
                  onClick={() => setShowCreateModal(false)}
                  className="flex-1 py-2 bg-slate-700 hover:bg-slate-600 text-white rounded-button transition-colors"
                >
                  Cancelar
                </button>
                <button
                  onClick={handleSaveService}
                  className="flex-1 py-2 bg-gradient-to-r from-[#14B8A6] to-[#2563EB] hover:from-[#0F766E] hover:to-[#1E40AF] text-white rounded-button transition-all"
                >
                  {editingService ? 'Guardar Cambios' : 'Crear Servicio'}
                </button>
              </div>
            </div>
          </div>
        )}

        {/* Modal: Plantilla Recurrente */}
        {showTemplateModal && (
          <div className="fixed inset-0 bg-black/70 flex items-center justify-center z-50 p-4">
            <div className="bg-[#1E293B] border border-slate-700 rounded-card p-6 max-w-2xl w-full max-h-[90vh] overflow-y-auto">
              <div className="flex items-center gap-2 mb-4">
                <Repeat className="w-6 h-6 text-[#14B8A6]" />
                <h3 className="text-white text-xl">Crear Plantilla Recurrente</h3>
              </div>
              
              <p className="text-gray-400 text-sm mb-6">
                Crea servicios que se repiten automáticamente según la frecuencia que definas.
              </p>

              <div className="space-y-4">
                {/* Nombre */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Nombre de la plantilla *</label>
                  <input
                    type="text"
                    value={templateData.name}
                    onChange={(e) => setTemplateData({ ...templateData, name: e.target.value })}
                    placeholder="Ej: Mantenimiento Semanal CMPC Laja"
                    className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                  />
                </div>

                {/* Cliente y Planta */}
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <label className="block text-gray-400 text-sm mb-2">Cliente</label>
                    <select
                      value={templateData.client}
                      onChange={(e) => setTemplateData({ ...templateData, client: e.target.value })}
                      className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    >
                      <option value="CMPC">CMPC</option>
                      <option value="Arauco">Arauco</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-gray-400 text-sm mb-2">Planta</label>
                    <select
                      value={templateData.plant}
                      onChange={(e) => setTemplateData({ ...templateData, plant: e.target.value })}
                      className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    >
                      <option value="Laja">Laja</option>
                      <option value="Valdivia">Valdivia</option>
                      <option value="Constitución">Constitución</option>
                      <option value="Nacimiento">Nacimiento</option>
                    </select>
                  </div>
                </div>

                {/* Turno */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Turno</label>
                  <div className="flex gap-4">
                    <label className="flex items-center gap-2">
                      <input
                        type="radio"
                        checked={templateData.shift === 'dia'}
                        onChange={() => setTemplateData({ ...templateData, shift: 'dia', startTime: '08:00', endTime: '17:00' })}
                      />
                      <Sun className="w-4 h-4 text-yellow-400" />
                      <span className="text-white">Día</span>
                    </label>
                    <label className="flex items-center gap-2">
                      <input
                        type="radio"
                        checked={templateData.shift === 'noche'}
                        onChange={() => setTemplateData({ ...templateData, shift: 'noche', startTime: '20:00', endTime: '05:00' })}
                      />
                      <Moon className="w-4 h-4 text-blue-400" />
                      <span className="text-white">Noche</span>
                    </label>
                  </div>
                </div>

                {/* Frecuencia */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Frecuencia</label>
                  <select
                    value={templateData.frequency}
                    onChange={(e) => setTemplateData({ ...templateData, frequency: e.target.value as any })}
                    className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                  >
                    <option value="daily">Diario</option>
                    <option value="weekly">Semanal</option>
                    <option value="monthly">Mensual</option>
                  </select>
                </div>

                {/* Días de la semana (solo si es semanal) */}
                {templateData.frequency === 'weekly' && (
                  <div>
                    <label className="block text-gray-400 text-sm mb-2">Días de la semana</label>
                    <div className="flex gap-2 flex-wrap">
                      {['L', 'M', 'X', 'J', 'V', 'S', 'D'].map((day, index) => (
                        <button
                          key={index}
                          onClick={() => {
                            const newDays = templateData.daysOfWeek.includes(index)
                              ? templateData.daysOfWeek.filter(d => d !== index)
                              : [...templateData.daysOfWeek, index];
                            setTemplateData({ ...templateData, daysOfWeek: newDays });
                          }}
                          className={`w-10 h-10 rounded-full transition-all ${
                            templateData.daysOfWeek.includes(index)
                              ? 'bg-[#14B8A6] text-white'
                              : 'bg-[#0F172A] text-gray-400 border border-slate-700'
                          }`}
                        >
                          {day}
                        </button>
                      ))}
                    </div>
                  </div>
                )}

                {/* Cuadrilla */}
                <div>
                  <label className="block text-gray-400 text-sm mb-3">Cuadrilla requerida</label>
                  <div className="grid grid-cols-4 gap-4">
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Supervisor</label>
                      <input
                        type="number"
                        min="0"
                        value={templateData.supervisor}
                        onChange={(e) => setTemplateData({ ...templateData, supervisor: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Chofer</label>
                      <input
                        type="number"
                        min="0"
                        value={templateData.chofer}
                        onChange={(e) => setTemplateData({ ...templateData, chofer: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Operarios</label>
                      <input
                        type="number"
                        min="0"
                        value={templateData.operarios}
                        onChange={(e) => setTemplateData({ ...templateData, operarios: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                    <div>
                      <label className="block text-gray-400 text-xs mb-1">Ayudantes</label>
                      <input
                        type="number"
                        min="0"
                        value={templateData.ayudantes}
                        onChange={(e) => setTemplateData({ ...templateData, ayudantes: parseInt(e.target.value) })}
                        className="w-full px-3 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>
                  </div>
                </div>

                {/* Repetir hasta */}
                <div>
                  <label className="block text-gray-400 text-sm mb-2">Repetir hasta *</label>
                  <input
                    type="date"
                    value={templateData.until}
                    onChange={(e) => setTemplateData({ ...templateData, until: e.target.value })}
                    className="w-full px-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                  />
                </div>

                {/* Preview */}
                <div className="bg-[#0F172A] border border-slate-700 rounded-card p-4">
                  <p className="text-gray-400 text-sm mb-2">Vista previa:</p>
                  <p className="text-white text-sm">
                    {templateData.name || 'Plantilla sin nombre'} - {templateData.client} {templateData.plant}
                  </p>
                  <p className="text-gray-400 text-xs mt-1">
                    {templateData.frequency === 'daily' && 'Todos los días'}
                    {templateData.frequency === 'weekly' && `Cada ${['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'].filter((_, i) => templateData.daysOfWeek.includes(i)).join(', ')}`}
                    {templateData.frequency === 'monthly' && 'Mensual'}
                    {' - '}
                    {templateData.shift === 'dia' ? '08:00' : '20:00'}
                    {templateData.until && ` hasta ${new Date(templateData.until).toLocaleDateString('es-ES')}`}
                  </p>
                </div>
              </div>

              <div className="flex gap-3 mt-6">
                <button
                  onClick={() => setShowTemplateModal(false)}
                  className="flex-1 py-2 bg-slate-700 hover:bg-slate-600 text-white rounded-button transition-colors"
                >
                  Cancelar
                </button>
                <button
                  onClick={handleCreateTemplate}
                  className="flex-1 py-2 bg-gradient-to-r from-[#14B8A6] to-[#2563EB] hover:from-[#0F766E] hover:to-[#1E40AF] text-white rounded-button transition-all flex items-center justify-center gap-2"
                >
                  <CalendarRange className="w-4 h-4" />
                  Generar Servicios
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
    </DndProvider>
  );
}
