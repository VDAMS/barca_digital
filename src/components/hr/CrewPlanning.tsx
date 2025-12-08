import { useState } from 'react';
import { Plus, Users, MapPin, Calendar, Clock, Edit, Trash2, UserPlus, CheckCircle, AlertCircle, X, Search, Navigation, FileText, Map as MapIcon, Filter, Zap, TrendingUp, Sun, Moon, Sunset, Minus, ChevronRight } from 'lucide-react';
import { toast } from 'sonner';

interface CrewMember {
  id: string;
  name: string;
  avatar: string;
  role: 'supervisor' | 'chofer' | 'operario' | 'ayudante';
  phone: string;
  skills: string[];
  status: 'available' | 'assigned' | 'on-leave';
}

interface Service {
  id: string;
  type: 'planificado' | 'spot';
  title: string;
  client: string;
  plant: string;
  address: string;
  priority: 'high' | 'medium' | 'low';
  status: 'pending' | 'in-progress' | 'completed';
  estimatedHours: number;
  shift: 'dia' | 'noche';
  assignedCrew?: string;
  coordinates: { lat: number; lng: number };
  startDate: string;
  startTime: string;
  endTime: string;
}

interface Crew {
  id: string;
  name: string;
  supervisor: CrewMember;
  chofer: CrewMember;
  operarios: CrewMember[];
  currentLocation: string;
  coordinates: { lat: number; lng: number };
  shift: 'dia' | 'noche';
  status: 'active' | 'inactive' | 'scheduled' | 'on-route';
  currentService?: Service;
  completedToday: number;
  hoursWorked: number;
  color: string;
}

interface WorkerWithScore extends CrewMember {
  points: number;
  hoursWorked: number;
  distance?: number;
  matchScore?: number;
  location?: string;
}

const availableEmployees: WorkerWithScore[] = [
  // Conductores
  {
    id: 'c1',
    name: 'Sandra Herrera',
    avatar: 'SH',
    role: 'chofer',
    phone: '+56 9 8765 4323',
    skills: ['Transporte', 'Licencia A2'],
    status: 'available',
    points: 45,
    hoursWorked: 2.5,
    distance: 12.3,
    matchScore: 95,
    location: 'Los Ángeles',
  },
  {
    id: 'c2',
    name: 'Carlos Ramírez',
    avatar: 'CR',
    role: 'chofer',
    phone: '+56 9 8765 4324',
    skills: ['Licencia A3', 'GPS'],
    status: 'available',
    points: 52,
    hoursWorked: 1.0,
    distance: 8.5,
    matchScore: 98,
    location: 'Laja',
  },
  // Supervisores
  {
    id: 's1',
    name: 'Patricia Morales',
    avatar: 'PM',
    role: 'supervisor',
    phone: '+56 9 8765 4325',
    skills: ['Liderazgo', 'Seguridad', 'CMPC'],
    status: 'available',
    points: 78,
    hoursWorked: 3.5,
    distance: 15.2,
    matchScore: 92,
    location: 'Nacimiento',
  },
  {
    id: 's2',
    name: 'Ricardo Silva',
    avatar: 'RS',
    role: 'supervisor',
    phone: '+56 9 8765 4326',
    skills: ['Control', 'Planificación', 'Arauco'],
    status: 'available',
    points: 65,
    hoursWorked: 2.0,
    distance: 18.7,
    matchScore: 88,
    location: 'Cabrero',
  },
  // Operarios
  {
    id: 'o1',
    name: 'Rodrigo Guzmán',
    avatar: 'RG',
    role: 'operario',
    phone: '+56 9 8765 4321',
    skills: ['Electricidad', 'Agua Potable'],
    status: 'available',
    points: 25,
    hoursWorked: 0.5,
    distance: 5.2,
    matchScore: 94,
    location: 'Laja',
  },
  {
    id: 'o2',
    name: 'Víctor Torres',
    avatar: 'VT',
    role: 'operario',
    phone: '+56 9 8765 4327',
    skills: ['Construcción', 'Soldadura'],
    status: 'available',
    points: 30,
    hoursWorked: 1.0,
    distance: 22.1,
    matchScore: 85,
    location: 'Mulchén',
  },
  {
    id: 'o3',
    name: 'Javier Saez',
    avatar: 'JS',
    role: 'operario',
    phone: '+56 9 8765 4328',
    skills: ['Instalación', 'Agua Potable'],
    status: 'available',
    points: 37,
    hoursWorked: 1.0,
    distance: 9.8,
    matchScore: 91,
    location: 'Los Ángeles',
  },
  {
    id: 'o4',
    name: 'Roberto Fuentes',
    avatar: 'RF',
    role: 'operario',
    phone: '+56 9 8765 4329',
    skills: ['Apoyo Operativo', 'Mantenimiento'],
    status: 'available',
    points: 42,
    hoursWorked: 2.5,
    distance: 14.5,
    matchScore: 87,
    location: 'Nacimiento',
  },
  {
    id: 'o5',
    name: 'Luis Rojas',
    avatar: 'LR',
    role: 'operario',
    phone: '+56 9 8765 4330',
    skills: ['Producción', 'Descarga'],
    status: 'available',
    points: 28,
    hoursWorked: 0.0,
    distance: 7.3,
    matchScore: 89,
    location: 'Laja',
  },
  {
    id: 'o6',
    name: 'Francisco Bravo',
    avatar: 'FB',
    role: 'operario',
    phone: '+56 9 8765 4331',
    skills: ['Logística', 'Descarga'],
    status: 'available',
    points: 33,
    hoursWorked: 1.5,
    distance: 11.2,
    matchScore: 86,
    location: 'Los Ángeles',
  },
  // Ayudantes
  {
    id: 'a1',
    name: 'Miguel Vargas',
    avatar: 'MV',
    role: 'ayudante',
    phone: '+56 9 8765 4332',
    skills: ['Apoyo General', 'Descarga'],
    status: 'available',
    points: 15,
    hoursWorked: 0.0,
    distance: 6.8,
    matchScore: 90,
    location: 'Laja',
  },
  {
    id: 'a2',
    name: 'Diego Muñoz',
    avatar: 'DM',
    role: 'ayudante',
    phone: '+56 9 8765 4333',
    skills: ['Limpieza', 'Apoyo'],
    status: 'available',
    points: 20,
    hoursWorked: 1.0,
    distance: 10.5,
    matchScore: 88,
    location: 'Los Ángeles',
  },
  {
    id: 'a3',
    name: 'Cristian Soto',
    avatar: 'CS',
    role: 'ayudante',
    phone: '+56 9 8765 4334',
    skills: ['Carga', 'Transporte'],
    status: 'available',
    points: 18,
    hoursWorked: 0.5,
    distance: 13.2,
    matchScore: 85,
    location: 'Nacimiento',
  },
];

const services: Service[] = [
  {
    id: 'srv1',
    type: 'planificado',
    title: 'Turno noche – Apoyo operativo',
    client: 'CMPC',
    plant: 'CMPC – LAJA',
    address: 'Planta Laja, Región del Biobío',
    priority: 'high',
    status: 'in-progress',
    estimatedHours: 8,
    shift: 'noche',
    assignedCrew: 'c1',
    coordinates: { lat: -37.2833, lng: -72.7167 },
    startDate: '2024-12-03',
    startTime: '22:00',
    endTime: '06:00',
  },
  {
    id: 'srv2',
    type: 'planificado',
    title: 'Mantenimiento preventivo mensual',
    client: 'CMPC',
    plant: 'CMPC – NACIMIENTO',
    address: 'Planta Nacimiento, Región del Biobío',
    priority: 'medium',
    status: 'in-progress',
    estimatedHours: 12,
    shift: 'dia',
    assignedCrew: 'c2',
    coordinates: { lat: -37.5000, lng: -72.6667 },
    startDate: '2024-12-03',
    startTime: '07:00',
    endTime: '19:00',
  },
  {
    id: 'srv3',
    type: 'spot',
    title: 'Cuadrilla extra SPOT – Descarga urgente',
    client: 'Arauco',
    plant: 'ARAUCO – HORCONES',
    address: 'Planta Horcones, Región del Biobío',
    priority: 'high',
    status: 'pending',
    estimatedHours: 4,
    shift: 'dia',
    coordinates: { lat: -37.2500, lng: -73.0833 },
    startDate: '2024-12-03',
    startTime: '18:00',
    endTime: '22:00',
  },
  {
    id: 'srv4',
    type: 'planificado',
    title: 'Apoyo producción turno día',
    client: 'CMPC',
    plant: 'CMPC – LAJA',
    address: 'Planta Laja, Región del Biobío',
    priority: 'medium',
    status: 'pending',
    estimatedHours: 8,
    shift: 'dia',
    coordinates: { lat: -37.2833, lng: -72.7167 },
    startDate: '2024-12-04',
    startTime: '07:00',
    endTime: '15:00',
  },
];

const crews: Crew[] = [
  {
    id: 'c1',
    name: 'Cuadrilla 1',
    supervisor: {
      id: 'sup1',
      name: 'José Pérez',
      avatar: 'JP',
      role: 'supervisor',
      phone: '+56 9 8765 1001',
      skills: ['Liderazgo', 'Supervisión', 'Seguridad'],
      status: 'assigned',
    },
    chofer: {
      id: 'ch1',
      name: 'Luis González',
      avatar: 'LG',
      role: 'chofer',
      phone: '+56 9 8765 1002',
      skills: ['Transporte', 'Licencia A2'],
      status: 'assigned',
    },
    operarios: [
      {
        id: 'op1',
        name: 'Juan Soto',
        avatar: 'JS',
        role: 'operario',
        phone: '+56 9 8765 1003',
        skills: ['Apoyo Operativo', 'Producción'],
        status: 'assigned',
      },
      {
        id: 'op2',
        name: 'Paula Herrera',
        avatar: 'PH',
        role: 'operario',
        phone: '+56 9 8765 1004',
        skills: ['Mantenimiento', 'Seguridad'],
        status: 'assigned',
      },
      {
        id: 'op3',
        name: 'Nicolás Reyes',
        avatar: 'NR',
        role: 'operario',
        phone: '+56 9 8765 1005',
        skills: ['Descarga', 'Producción'],
        status: 'assigned',
      },
    ],
    currentLocation: 'CMPC – LAJA',
    coordinates: { lat: -37.2833, lng: -72.7167 },
    shift: 'noche',
    status: 'active',
    currentService: services[0],
    completedToday: 2,
    hoursWorked: 6.5,
    color: 'blue',
  },
  {
    id: 'c2',
    name: 'Cuadrilla 2',
    supervisor: {
      id: 'sup2',
      name: 'Carolina Muñoz',
      avatar: 'CM',
      role: 'supervisor',
      phone: '+56 9 8765 2001',
      skills: ['Liderazgo', 'Planificación', 'Control'],
      status: 'assigned',
    },
    chofer: {
      id: 'ch2',
      name: 'Daniel Rojas',
      avatar: 'DR',
      role: 'chofer',
      phone: '+56 9 8765 2002',
      skills: ['Transporte', 'Licencia A3'],
      status: 'assigned',
    },
    operarios: [
      {
        id: 'op4',
        name: 'Marcelo Fuentes',
        avatar: 'MF',
        role: 'operario',
        phone: '+56 9 8765 2003',
        skills: ['Mantenimiento', 'Electricidad'],
        status: 'assigned',
      },
      {
        id: 'op5',
        name: 'Andrea Silva',
        avatar: 'AS',
        role: 'operario',
        phone: '+56 9 8765 2004',
        skills: ['Producción', 'Control Calidad'],
        status: 'assigned',
      },
    ],
    currentLocation: 'CMPC – NACIMIENTO',
    coordinates: { lat: -37.5000, lng: -72.6667 },
    shift: 'dia',
    status: 'active',
    currentService: services[1],
    completedToday: 1,
    hoursWorked: 5.0,
    color: 'teal',
  },
  {
    id: 'c3',
    name: 'Cuadrilla 3',
    supervisor: {
      id: 'sup3',
      name: 'Rodrigo Vega',
      avatar: 'RV',
      role: 'supervisor',
      phone: '+56 9 8765 3001',
      skills: ['Liderazgo', 'Seguridad Industrial'],
      status: 'assigned',
    },
    chofer: {
      id: 'ch3',
      name: 'Patricia Torres',
      avatar: 'PT',
      role: 'chofer',
      phone: '+56 9 8765 3002',
      skills: ['Transporte', 'Licencia A2'],
      status: 'assigned',
    },
    operarios: [
      {
        id: 'op6',
        name: 'Cristian Díaz',
        avatar: 'CD',
        role: 'operario',
        phone: '+56 9 8765 3003',
        skills: ['Descarga', 'Logística'],
        status: 'assigned',
      },
    ],
    currentLocation: 'Base Central',
    coordinates: { lat: -37.4667, lng: -72.3500 },
    shift: 'dia',
    status: 'scheduled',
    completedToday: 0,
    hoursWorked: 0,
    color: 'purple',
  },
];

export function CrewPlanning() {
  const [viewMode, setViewMode] = useState<'overview' | 'map' | 'services'>('overview');
  const [showCreateModal, setShowCreateModal] = useState(false);
  const [selectedCrew, setSelectedCrew] = useState<Crew | null>(null);
  const [selectedService, setSelectedService] = useState<Service | null>(null);
  const [currentStep, setCurrentStep] = useState<1 | 2>(1);
  const [workerFilter, setWorkerFilter] = useState<'todos' | 'conductores' | 'supervisores' | 'operarios' | 'ayudantes'>('todos');
  const [searchWorker, setSearchWorker] = useState('');
  
  // Estado para el nuevo formulario de cuadrilla
  const [newCrewForm, setNewCrewForm] = useState({
    date: '',
    startTime: '',
    shiftType: 'dia' as 'dia' | 'noche' | 'spot',
    plant: '',
    conductores: 1,
    supervisores: 1,
    operarios: 2,
    ayudantes: 1,
  });

  // Estado para la cuadrilla que se está armando
  const [selectedWorkers, setSelectedWorkers] = useState<{
    conductores: CrewMember[];
    supervisores: CrewMember[];
    operarios: CrewMember[];
    ayudantes: CrewMember[];
  }>({
    conductores: [],
    supervisores: [],
    operarios: [],
    ayudantes: [],
  });

  // Filtrar trabajadores según rol seleccionado y búsqueda
  const filteredWorkers = availableEmployees.filter(worker => {
    const matchesRole = workerFilter === 'todos' || 
      (workerFilter === 'conductores' && worker.role === 'chofer') ||
      (workerFilter === 'supervisores' && worker.role === 'supervisor') ||
      (workerFilter === 'operarios' && worker.role === 'operario') ||
      (workerFilter === 'ayudantes' && worker.role === 'ayudante');
    
    const matchesSearch = searchWorker === '' || 
      worker.name.toLowerCase().includes(searchWorker.toLowerCase()) ||
      worker.role.toLowerCase().includes(searchWorker.toLowerCase());
    
    // No mostrar trabajadores ya seleccionados
    const isNotSelected = ![
      ...selectedWorkers.conductores,
      ...selectedWorkers.supervisores,
      ...selectedWorkers.operarios,
      ...selectedWorkers.ayudantes
    ].some(w => w.id === worker.id);
    
    return matchesRole && matchesSearch && isNotSelected;
  }).sort((a, b) => (b.matchScore || 0) - (a.matchScore || 0)); // Ordenar por match score

  // Función AUTO-LLENADO: Selecciona automáticamente los mejores trabajadores
  const autoFillCrew = () => {
    const newSelection = {
      conductores: [] as CrewMember[],
      supervisores: [] as CrewMember[],
      operarios: [] as CrewMember[],
      ayudantes: [] as CrewMember[],
    };

    // Ordenar todos por match score
    const sortedWorkers = [...availableEmployees].sort((a, b) => (b.matchScore || 0) - (a.matchScore || 0));

    // Seleccionar conductores
    const conductores = sortedWorkers.filter(w => w.role === 'chofer').slice(0, newCrewForm.conductores);
    newSelection.conductores = conductores;

    // Seleccionar supervisores
    const supervisores = sortedWorkers.filter(w => w.role === 'supervisor').slice(0, newCrewForm.supervisores);
    newSelection.supervisores = supervisores;

    // Seleccionar operarios
    const operarios = sortedWorkers.filter(w => w.role === 'operario').slice(0, newCrewForm.operarios);
    newSelection.operarios = operarios;

    // Seleccionar ayudantes
    const ayudantes = sortedWorkers.filter(w => w.role === 'ayudante').slice(0, newCrewForm.ayudantes);
    newSelection.ayudantes = ayudantes;

    setSelectedWorkers(newSelection);

    const totalSelected = 
      newSelection.conductores.length +
      newSelection.supervisores.length +
      newSelection.operarios.length +
      newSelection.ayudantes.length;

    toast.success('¡Cuadrilla armada automáticamente!', {
      description: `${totalSelected} trabajadores asignados con IA`,
      duration: 3000,
    });
  };

  // Función para agregar trabajador a la cuadrilla manualmente
  const addWorkerToCrew = (worker: WorkerWithScore) => {
    if (worker.role === 'chofer' && selectedWorkers.conductores.length < newCrewForm.conductores) {
      setSelectedWorkers({...selectedWorkers, conductores: [...selectedWorkers.conductores, worker]});
      toast.success(`${worker.name} agregado`, {
        description: `Conductor asignado • Match: ${worker.matchScore}%`,
      });
    } else if (worker.role === 'supervisor' && selectedWorkers.supervisores.length < newCrewForm.supervisores) {
      setSelectedWorkers({...selectedWorkers, supervisores: [...selectedWorkers.supervisores, worker]});
      toast.success(`${worker.name} agregado`, {
        description: `Supervisor asignado • Match: ${worker.matchScore}%`,
      });
    } else if (worker.role === 'operario' && selectedWorkers.operarios.length < newCrewForm.operarios) {
      setSelectedWorkers({...selectedWorkers, operarios: [...selectedWorkers.operarios, worker]});
      toast.success(`${worker.name} agregado`, {
        description: `Operario asignado • Match: ${worker.matchScore}%`,
      });
    } else if (worker.role === 'ayudante' && selectedWorkers.ayudantes.length < newCrewForm.ayudantes) {
      setSelectedWorkers({...selectedWorkers, ayudantes: [...selectedWorkers.ayudantes, worker]});
      toast.success(`${worker.name} agregado`, {
        description: `Ayudante asignado • Match: ${worker.matchScore}%`,
      });
    } else {
      toast.error('Cupo completo', {
        description: 'Ya tienes todos los trabajadores de este rol',
      });
    }
  };

  // Función para remover trabajador de la cuadrilla
  const removeWorkerFromCrew = (workerId: string, role: 'conductores' | 'supervisores' | 'operarios' | 'ayudantes') => {
    setSelectedWorkers({
      ...selectedWorkers,
      [role]: selectedWorkers[role].filter(w => w.id !== workerId)
    });
    toast.info('Trabajador removido');
  };

  // Calcular ruta optimizada
  const calculateRoute = () => {
    const allWorkers = [
      ...selectedWorkers.conductores,
      ...selectedWorkers.supervisores,
      ...selectedWorkers.operarios,
      ...selectedWorkers.ayudantes
    ];
    const totalDistance = allWorkers.reduce((sum, w) => sum + (w.distance || 0), 0);
    const estimatedTime = Math.round(totalDistance * 1.4); // ~1.4 min por km
    return { totalDistance, estimatedTime, workers: allWorkers };
  };

  const route = calculateRoute();

  // Función para cambiar el tipo de turno y auto-ajustar la hora
  const handleShiftChange = (shift: 'dia' | 'noche' | 'spot') => {
    if (shift === 'dia') {
      setNewCrewForm({...newCrewForm, shiftType: shift, startTime: '08:00'});
      toast.success('Turno Diurno seleccionado', {
        description: 'Hora automática: 08:00',
        duration: 2000,
      });
    } else if (shift === 'noche') {
      setNewCrewForm({...newCrewForm, shiftType: shift, startTime: '20:00'});
      toast.success('Turno Nocturno seleccionado', {
        description: 'Hora automática: 20:00',
        duration: 2000,
      });
    } else if (shift === 'spot') {
      setNewCrewForm({...newCrewForm, shiftType: shift, startTime: ''});
      toast.warning('⚡ Turno SPOT seleccionado', {
        description: 'Selecciona tu hora manualmente',
        duration: 3000,
      });
    }
  };

  const stats = {
    activeCrews: crews.filter(c => c.status === 'active').length,
    totalMembers: crews.reduce((sum, c) => sum + c.operarios.length + 2, 0), // +2 para supervisor y chofer
    pendingServices: services.filter(s => s.status === 'pending').length,
    spotServices: services.filter(s => s.type === 'spot').length,
    completedToday: crews.reduce((sum, c) => sum + c.completedToday, 0),
    serviceCoverage: ((services.filter(s => s.assignedCrew).length / services.length) * 100).toFixed(0),
  };

  const getPriorityColor = (priority: string) => {
    switch (priority) {
      case 'high':
        return 'bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400 border-red-300 dark:border-red-700';
      case 'medium':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400 border-orange-300 dark:border-orange-700';
      case 'low':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400 border-blue-300 dark:border-blue-700';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getStatusColor = (status: string) => {
    switch (status) {
      case 'active':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'inactive':
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
      case 'scheduled':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400';
      case 'on-route':
        return 'bg-purple-100 dark:bg-purple-900/30 text-purple-700 dark:text-purple-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getServiceStatusColor = (status: string) => {
    switch (status) {
      case 'completed':
        return 'bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400';
      case 'in-progress':
        return 'bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400';
      case 'pending':
        return 'bg-orange-100 dark:bg-orange-900/30 text-orange-700 dark:text-orange-400';
      default:
        return 'bg-gray-100 dark:bg-gray-900/30 text-gray-700 dark:text-gray-400';
    }
  };

  const getServiceTypeColor = (type: string) => {
    return type === 'spot' 
      ? 'bg-red-500 text-white'
      : 'bg-blue-600 text-white';
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h2 className="text-gray-900 dark:text-white text-2xl">Planificación de Cuadrillas</h2>
          <p className="text-gray-500 dark:text-gray-400 text-sm mt-1">
            De Excel y WhatsApp a un control total de tus cuadrillas
          </p>
        </div>
        
        <button 
          onClick={() => setShowCreateModal(true)}
          className="flex items-center gap-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white px-4 py-2 rounded-button transition-colors shadow-barca-1"
        >
          <Plus className="w-5 h-5" />
          <span className="hidden sm:inline">Nueva Cuadrilla</span>
          <span className="sm:hidden">Nueva</span>
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 gap-3 sm:gap-4">
        <div className="bg-gradient-to-br from-[#14B8A6] to-[#0F766E] rounded-card p-4 text-white shadow-barca-1">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-teal-100 text-xs">Cuadrillas Activas</p>
              <p className="text-3xl sm:text-4xl mt-2">{stats.activeCrews}</p>
              <p className="text-teal-100 text-xs mt-1">En terreno</p>
            </div>
            <div className="bg-white/20 p-2 rounded-button flex-shrink-0">
              <Users className="w-5 h-5" />
            </div>
          </div>
        </div>

        <div className="bg-gradient-to-br from-[#2563EB] to-[#1E40AF] rounded-card p-4 text-white shadow-barca-1">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-blue-100 text-xs">Personal Asignado</p>
              <p className="text-3xl sm:text-4xl mt-2">{stats.totalMembers}</p>
              <p className="text-blue-100 text-xs mt-1">Trabajadores</p>
            </div>
            <div className="bg-white/20 p-2 rounded-button flex-shrink-0">
              <UserPlus className="w-5 h-5" />
            </div>
          </div>
        </div>

        <div className="bg-gradient-to-br from-orange-500 to-orange-600 rounded-card p-4 text-white shadow-barca-1">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-orange-100 text-xs">Servicios Pendientes</p>
              <p className="text-3xl sm:text-4xl mt-2">{stats.pendingServices}</p>
              <p className="text-orange-100 text-xs mt-1">Sin asignar</p>
            </div>
            <div className="bg-white/20 p-2 rounded-button flex-shrink-0">
              <AlertCircle className="w-5 h-5" />
            </div>
          </div>
        </div>

        <div className="bg-gradient-to-br from-red-500 to-red-600 rounded-card p-4 text-white shadow-barca-1">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-red-100 text-xs">Servicios SPOT</p>
              <p className="text-3xl sm:text-4xl mt-2">{stats.spotServices}</p>
              <p className="text-red-100 text-xs mt-1">Urgentes</p>
            </div>
            <div className="bg-white/20 p-2 rounded-button flex-shrink-0">
              <Zap className="w-5 h-5" />
            </div>
          </div>
        </div>

        <div className="bg-gradient-to-br from-purple-500 to-purple-600 rounded-card p-4 text-white shadow-barca-1">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-purple-100 text-xs">Completados Hoy</p>
              <p className="text-3xl sm:text-4xl mt-2">{stats.completedToday}</p>
              <p className="text-purple-100 text-xs mt-1">Servicios</p>
            </div>
            <div className="bg-white/20 p-2 rounded-button flex-shrink-0">
              <CheckCircle className="w-5 h-5" />
            </div>
          </div>
        </div>

        <div className="bg-gradient-to-br from-green-500 to-green-600 rounded-card p-4 text-white shadow-barca-1">
          <div className="flex items-start justify-between">
            <div>
              <p className="text-green-100 text-xs">Cobertura</p>
              <p className="text-3xl sm:text-4xl mt-2">{stats.serviceCoverage}%</p>
              <p className="text-green-100 text-xs mt-1">Meta: {'>'}95%</p>
            </div>
            <div className="bg-white/20 p-2 rounded-button flex-shrink-0">
              <TrendingUp className="w-5 h-5" />
            </div>
          </div>
        </div>
      </div>

      {/* View Mode Tabs */}
      <div className="bg-white dark:bg-slate-800 rounded-card p-1 border border-gray-200 dark:border-slate-700 inline-flex shadow-barca-1 overflow-x-auto">
        <button
          onClick={() => setViewMode('overview')}
          className={`px-4 sm:px-6 py-2 rounded-button transition-all whitespace-nowrap ${
            viewMode === 'overview'
              ? 'bg-[#2563EB] text-white shadow-barca-2'
              : 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-slate-700'
          }`}
        >
          <Users className="w-4 h-4 inline mr-2" />
          <span className="hidden sm:inline">Vista General</span>
          <span className="sm:hidden">General</span>
        </button>
        <button
          onClick={() => setViewMode('map')}
          className={`px-4 sm:px-6 py-2 rounded-button transition-all whitespace-nowrap ${
            viewMode === 'map'
              ? 'bg-[#2563EB] text-white shadow-barca-2'
              : 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-slate-700'
          }`}
        >
          <MapIcon className="w-4 h-4 inline mr-2" />
          <span className="hidden sm:inline">Mapa en Vivo</span>
          <span className="sm:hidden">Mapa</span>
        </button>
        <button
          onClick={() => setViewMode('services')}
          className={`px-4 sm:px-6 py-2 rounded-button transition-all whitespace-nowrap ${
            viewMode === 'services'
              ? 'bg-[#2563EB] text-white shadow-barca-2'
              : 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-slate-700'
          }`}
        >
          <FileText className="w-4 h-4 inline mr-2" />
          <span className="hidden sm:inline">Servicios</span>
          <span className="sm:hidden">Servicios</span>
        </button>
      </div>

      {/* Main Content */}
      {viewMode === 'overview' && (
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-4 sm:gap-6">
          {/* Crews List */}
          <div className="lg:col-span-2 space-y-4">
            {crews.map((crew) => (
              <div
                key={crew.id}
                className="bg-white dark:bg-slate-800 rounded-card border border-gray-200 dark:border-slate-700 overflow-hidden hover:shadow-barca-2 transition-all shadow-barca-1"
              >
                <div className="p-4 sm:p-6">
                  {/* Crew Header */}
                  <div className="flex items-start justify-between mb-4 gap-3">
                    <div className="flex items-center gap-3 flex-1 min-w-0">
                      <div className={`w-2 sm:w-3 h-12 rounded-pill flex-shrink-0 ${
                        crew.color === 'blue' ? 'bg-[#2563EB]' :
                        crew.color === 'teal' ? 'bg-[#14B8A6]' :
                        crew.color === 'purple' ? 'bg-purple-500' : 'bg-[#2563EB]'
                      }`} />
                      <div className="min-w-0 flex-1">
                        <h3 className="text-gray-900 dark:text-white text-base sm:text-lg truncate">{crew.name}</h3>
                        <div className="flex items-center gap-2 mt-1 flex-wrap">
                          <span className={`inline-block px-2 sm:px-3 py-1 rounded-pill text-xs ${getStatusColor(crew.status)}`}>
                            {crew.status === 'active' ? '🟢 Activa' : 
                             crew.status === 'on-route' ? '🚗 En ruta' : 
                             crew.status === 'scheduled' ? '📅 Programada' : 'Inactiva'}
                          </span>
                          <span className="px-2 sm:px-3 py-1 bg-gray-100 dark:bg-slate-700 text-gray-700 dark:text-gray-300 rounded-pill text-xs">
                            {crew.shift === 'dia' ? '☀️ Turno Día' : '🌙 Turno Noche'}
                          </span>
                        </div>
                      </div>
                    </div>
                    
                    <div className="flex gap-1 sm:gap-2 flex-shrink-0">
                      <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors">
                        <Edit className="w-4 h-4 text-gray-600 dark:text-gray-400" />
                      </button>
                      <button className="p-2 hover:bg-gray-100 dark:hover:bg-slate-700 rounded-button transition-colors">
                        <Navigation className="w-4 h-4 text-[#2563EB]" />
                      </button>
                    </div>
                  </div>

                  {/* Current Location */}
                  <div className="flex items-center gap-2 text-sm text-gray-600 dark:text-gray-400 mb-4 bg-gray-50 dark:bg-slate-900 p-3 rounded-button">
                    <MapPin className="w-4 h-4 text-red-500 flex-shrink-0" />
                    <span className="truncate">{crew.currentLocation}</span>
                  </div>

                  {/* Team Members */}
                  <div className="mb-4">
                    <p className="text-xs text-gray-500 dark:text-gray-400 mb-2">
                      Equipo ({crew.operarios.length + 2} personas)
                    </p>
                    <div className="flex -space-x-2">
                      {/* Supervisor */}
                      <div className="w-8 h-8 bg-gradient-to-br from-yellow-500 to-orange-500 rounded-full flex items-center justify-center text-white text-xs border-2 border-white dark:border-slate-800 ring-2 ring-yellow-400 flex-shrink-0" title="Supervisor">
                        {crew.supervisor.avatar}
                      </div>
                      {/* Chofer */}
                      <div className="w-8 h-8 bg-gradient-to-br from-[#14B8A6] to-[#0F766E] rounded-full flex items-center justify-center text-white text-xs border-2 border-white dark:border-slate-800 flex-shrink-0" title="Chofer">
                        {crew.chofer.avatar}
                      </div>
                      {/* Operarios */}
                      {crew.operarios.map((operario) => (
                        <div
                          key={operario.id}
                          className="w-8 h-8 bg-gradient-to-br from-[#2563EB] to-[#1E40AF] rounded-full flex items-center justify-center text-white text-xs border-2 border-white dark:border-slate-800 flex-shrink-0"
                          title="Operario"
                        >
                          {operario.avatar}
                        </div>
                      ))}
                    </div>
                  </div>

                  {/* Current Service */}
                  {crew.currentService ? (
                    <div className="bg-gradient-to-r from-blue-50 to-indigo-50 dark:from-blue-900/20 dark:to-indigo-900/20 border border-blue-200 dark:border-blue-800 p-4 rounded-button">
                      <div className="flex items-start justify-between mb-2 gap-2">
                        <div className="flex-1 min-w-0">
                          <div className="flex items-center gap-2 mb-1 flex-wrap">
                            <span className={`px-2 py-0.5 rounded-pill text-xs ${getServiceTypeColor(crew.currentService.type)}`}>
                              {crew.currentService.type === 'spot' ? '⚡ SPOT' : '📅 Planificado'}
                            </span>
                            <p className="text-sm text-gray-900 dark:text-white truncate flex-1">
                              {crew.currentService.title}
                            </p>
                          </div>
                          <p className="text-xs text-gray-600 dark:text-gray-400 truncate">
                            {crew.currentService.plant}
                          </p>
                          <p className="text-xs text-gray-500 dark:text-gray-500 mt-1">
                            {crew.currentService.startTime} - {crew.currentService.endTime}
                          </p>
                        </div>
                        <span className={`px-2 py-1 rounded-pill text-xs border ${getPriorityColor(crew.currentService.priority)} flex-shrink-0`}>
                          {crew.currentService.priority === 'high' ? '🔴 Alta' :
                           crew.currentService.priority === 'medium' ? '🟡 Media' : '🟢 Baja'}
                        </span>
                      </div>
                      
                      {/* Progress Bar */}
                      <div className="mt-3">
                        <div className="flex items-center justify-between text-xs mb-1">
                          <span className="text-gray-600 dark:text-gray-400">Progreso estimado</span>
                          <span className="text-[#2563EB]">
                            {Math.round((crew.hoursWorked / crew.currentService.estimatedHours) * 100)}%
                          </span>
                        </div>
                        <div className="w-full bg-white dark:bg-slate-700 rounded-pill h-2">
                          <div
                            className="bg-[#2563EB] h-2 rounded-pill transition-all"
                            style={{ width: `${Math.min((crew.hoursWorked / crew.currentService.estimatedHours) * 100, 100)}%` }}
                          />
                        </div>
                      </div>
                    </div>
                  ) : (
                    <div className="bg-gray-50 dark:bg-slate-900 p-4 rounded-button text-center">
                      <p className="text-sm text-gray-500 dark:text-gray-400">Sin servicio asignado</p>
                      <button 
                        onClick={() => {
                          setSelectedCrew(crew);
                        }}
                        className="text-sm text-[#2563EB] hover:underline mt-2"
                      >
                        Asignar servicio
                      </button>
                    </div>
                  )}

                  {/* Stats Row */}
                  <div className="grid grid-cols-3 gap-4 mt-4 pt-4 border-t border-gray-200 dark:border-slate-700">
                    <div className="text-center">
                      <p className="text-xs text-gray-500 dark:text-gray-400">Completados</p>
                      <p className="text-lg sm:text-xl text-gray-900 dark:text-white mt-1">{crew.completedToday}</p>
                    </div>
                    <div className="text-center">
                      <p className="text-xs text-gray-500 dark:text-gray-400">Horas</p>
                      <p className="text-lg sm:text-xl text-gray-900 dark:text-white mt-1">{crew.hoursWorked}h</p>
                    </div>
                    <div className="text-center">
                      <p className="text-xs text-gray-500 dark:text-gray-400">Eficiencia</p>
                      <p className="text-lg sm:text-xl text-[#14B8A6] mt-1">95%</p>
                    </div>
                  </div>
                </div>
              </div>
            ))}
          </div>

          {/* Sidebar - Available Employees & Quick Actions */}
          <div className="space-y-4">
            {/* Quick Actions */}
            <div className="bg-white dark:bg-slate-800 rounded-card p-4 sm:p-6 border border-gray-200 dark:border-slate-700 shadow-barca-1">
              <h3 className="text-gray-900 dark:text-white mb-4">Acciones Rápidas</h3>
              <div className="space-y-2">
                <button className="w-full flex items-center gap-3 p-3 bg-blue-50 dark:bg-blue-900/20 hover:bg-blue-100 dark:hover:bg-blue-900/30 rounded-button transition-colors text-left">
                  <div className="bg-[#2563EB] p-2 rounded-button flex-shrink-0">
                    <Plus className="w-4 h-4 text-white" />
                  </div>
                  <div className="min-w-0">
                    <p className="text-sm text-gray-900 dark:text-white">Nuevo servicio</p>
                    <p className="text-xs text-gray-500 dark:text-gray-400 truncate">Crear servicio planificado</p>
                  </div>
                </button>
                
                <button className="w-full flex items-center gap-3 p-3 bg-red-50 dark:bg-red-900/20 hover:bg-red-100 dark:hover:bg-red-900/30 rounded-button transition-colors text-left">
                  <div className="bg-red-600 p-2 rounded-button flex-shrink-0">
                    <Zap className="w-4 h-4 text-white" />
                  </div>
                  <div className="min-w-0">
                    <p className="text-sm text-gray-900 dark:text-white">Servicio SPOT</p>
                    <p className="text-xs text-gray-500 dark:text-gray-400 truncate">Urgente / último minuto</p>
                  </div>
                </button>

                <button className="w-full flex items-center gap-3 p-3 bg-teal-50 dark:bg-teal-900/20 hover:bg-teal-100 dark:hover:bg-teal-900/30 rounded-button transition-colors text-left">
                  <div className="bg-[#14B8A6] p-2 rounded-button flex-shrink-0">
                    <MapIcon className="w-4 h-4 text-white" />
                  </div>
                  <div className="min-w-0">
                    <p className="text-sm text-gray-900 dark:text-white">Optimizar rutas</p>
                    <p className="text-xs text-gray-500 dark:text-gray-400 truncate">Planificar traslados</p>
                  </div>
                </button>
              </div>
            </div>

            {/* Available Employees */}
            <div className="bg-white dark:bg-slate-800 rounded-card p-4 sm:p-6 border border-gray-200 dark:border-slate-700 shadow-barca-1">
              <div className="flex items-center justify-between mb-4">
                <h3 className="text-gray-900 dark:text-white">Personal Disponible</h3>
                <span className="bg-green-100 dark:bg-green-900/30 text-green-700 dark:text-green-400 px-2 py-1 rounded-pill text-xs">
                  {availableEmployees.length}
                </span>
              </div>
              
              <div className="space-y-3">
                {availableEmployees.map((employee) => (
                  <div
                    key={employee.id}
                    className="flex items-start gap-3 p-3 bg-gray-50 dark:bg-slate-900 rounded-button hover:bg-gray-100 dark:hover:bg-slate-800 transition-colors cursor-pointer"
                  >
                    <div className={`w-10 h-10 rounded-full flex items-center justify-center text-white flex-shrink-0 ${
                      employee.role === 'supervisor' ? 'bg-gradient-to-br from-yellow-500 to-orange-500' :
                      employee.role === 'chofer' ? 'bg-gradient-to-br from-[#14B8A6] to-[#0F766E]' :
                      'bg-gradient-to-br from-gray-500 to-gray-600'
                    }`}>
                      {employee.avatar}
                    </div>
                    <div className="flex-1 min-w-0">
                      <p className="text-sm text-gray-900 dark:text-white truncate">{employee.name}</p>
                      <p className="text-xs text-gray-500 dark:text-gray-400 capitalize">{employee.role}</p>
                      <div className="flex flex-wrap gap-1 mt-1">
                        {employee.skills.slice(0, 2).map((skill, idx) => (
                          <span
                            key={idx}
                            className="px-2 py-0.5 bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400 rounded-pill text-xs"
                          >
                            {skill}
                          </span>
                        ))}
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      )}

      {viewMode === 'map' && (
        <div className="bg-white dark:bg-slate-800 rounded-card border border-gray-200 dark:border-slate-700 overflow-hidden shadow-barca-1">
          {/* Map Header */}
          <div className="p-4 sm:p-6 border-b border-gray-200 dark:border-slate-700">
            <div className="flex items-center justify-between gap-4">
              <h3 className="text-gray-900 dark:text-white">Ubicación en Tiempo Real</h3>
              <button className="px-3 py-1 bg-gray-100 dark:bg-slate-700 rounded-button text-sm text-gray-700 dark:text-gray-300 hover:bg-gray-200 dark:hover:bg-slate-600 transition-colors">
                Actualizar GPS
              </button>
            </div>
          </div>

          {/* Map Container */}
          <div className="relative h-[400px] sm:h-[600px] bg-gray-100 dark:bg-slate-900">
            {/* Simulated Map */}
            <div className="absolute inset-0 flex items-center justify-center">
              <div className="text-center">
                <MapIcon className="w-16 h-16 text-gray-400 mx-auto mb-4" />
                <p className="text-gray-500 dark:text-gray-400">Mapa de Región del Biobío</p>
                <p className="text-sm text-gray-400 dark:text-gray-500 mt-2">
                  Integración con Google Maps (CMPC Laja, Nacimiento, Arauco Horcones)
                </p>
              </div>
            </div>

            {/* Map Markers - Cuadrillas */}
            <div className="absolute top-20 left-10 sm:left-20 bg-[#2563EB] text-white p-3 rounded-button shadow-barca-2 animate-pulse">
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 bg-white rounded-full" />
                <div>
                  <p className="text-xs font-medium">Cuadrilla 1</p>
                  <p className="text-xs opacity-75">CMPC - LAJA</p>
                </div>
              </div>
            </div>

            <div className="absolute top-40 right-20 sm:right-32 bg-[#14B8A6] text-white p-3 rounded-button shadow-barca-2 animate-pulse">
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 bg-white rounded-full" />
                <div>
                  <p className="text-xs font-medium">Cuadrilla 2</p>
                  <p className="text-xs opacity-75">CMPC - NACIMIENTO</p>
                </div>
              </div>
            </div>

            <div className="absolute bottom-32 left-1/2 -translate-x-1/2 bg-purple-600 text-white p-3 rounded-button shadow-barca-2">
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 bg-white rounded-full" />
                <div>
                  <p className="text-xs font-medium">Cuadrilla 3</p>
                  <p className="text-xs opacity-75">Base Central</p>
                </div>
              </div>
            </div>

            {/* Plant Markers */}
            <div className="absolute top-24 left-1/4 bg-green-500 text-white p-2 rounded-full shadow-barca-2" title="Planta Industrial">
              <MapPin className="w-4 h-4" />
            </div>

            <div className="absolute top-44 right-1/3 bg-green-500 text-white p-2 rounded-full shadow-barca-2" title="Planta Industrial">
              <MapPin className="w-4 h-4" />
            </div>

            {/* SPOT Service Marker */}
            <div className="absolute bottom-44 right-1/4 bg-red-500 text-white p-2 rounded-full shadow-barca-2 animate-pulse" title="Servicio SPOT">
              <Zap className="w-4 h-4" />
            </div>
          </div>

          {/* Map Legend */}
          <div className="p-4 bg-gray-50 dark:bg-slate-900 border-t border-gray-200 dark:border-slate-700">
            <div className="flex flex-wrap items-center gap-4 sm:gap-6">
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 bg-[#2563EB] rounded-full" />
                <span className="text-xs sm:text-sm text-gray-600 dark:text-gray-400">Cuadrilla activa</span>
              </div>
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 bg-purple-600 rounded-full" />
                <span className="text-xs sm:text-sm text-gray-600 dark:text-gray-400">En base</span>
              </div>
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 bg-green-500 rounded-full" />
                <span className="text-xs sm:text-sm text-gray-600 dark:text-gray-400">Planta industrial</span>
              </div>
              <div className="flex items-center gap-2">
                <div className="w-3 h-3 bg-red-500 rounded-full" />
                <span className="text-xs sm:text-sm text-gray-600 dark:text-gray-400">Servicio SPOT</span>
              </div>
            </div>
          </div>
        </div>
      )}

      {viewMode === 'services' && (
        <div className="space-y-4">
          {/* Services Header */}
          <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
            <div className="flex flex-wrap gap-2">
              <button className="px-3 sm:px-4 py-2 bg-blue-100 dark:bg-blue-900/30 text-blue-700 dark:text-blue-400 rounded-button text-sm">
                Todos ({services.length})
              </button>
              <button className="px-3 sm:px-4 py-2 bg-gray-100 dark:bg-slate-700 text-gray-700 dark:text-gray-300 rounded-button text-sm">
                Planificados ({services.filter(s => s.type === 'planificado').length})
              </button>
              <button className="px-3 sm:px-4 py-2 bg-red-100 dark:bg-red-900/30 text-red-700 dark:text-red-400 rounded-button text-sm">
                SPOT ({services.filter(s => s.type === 'spot').length})
              </button>
              <button className="px-3 sm:px-4 py-2 bg-gray-100 dark:bg-slate-700 text-gray-700 dark:text-gray-300 rounded-button text-sm">
                Pendientes ({services.filter(s => s.status === 'pending').length})
              </button>
            </div>
            
            <button className="flex items-center gap-2 bg-[#2563EB] hover:bg-[#1E40AF] text-white px-4 py-2 rounded-button transition-colors shadow-barca-1">
              <Plus className="w-4 h-4" />
              Nuevo Servicio
            </button>
          </div>

          {/* Services List */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {services.map((service) => (
              <div
                key={service.id}
                className="bg-white dark:bg-slate-800 rounded-card p-4 sm:p-6 border border-gray-200 dark:border-slate-700 hover:shadow-barca-2 transition-all cursor-pointer shadow-barca-1"
                onClick={() => setSelectedService(service)}
              >
                <div className="flex items-start justify-between mb-3 gap-2">
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-2 mb-2 flex-wrap">
                      <span className={`px-2 py-1 rounded-pill text-xs ${getServiceTypeColor(service.type)}`}>
                        {service.type === 'spot' ? '⚡ SPOT' : '📅 Planificado'}
                      </span>
                      <span className={`px-2 py-1 rounded-pill text-xs border ${getPriorityColor(service.priority)}`}>
                        {service.priority === 'high' ? 'Alta' : service.priority === 'medium' ? 'Media' : 'Baja'}
                      </span>
                    </div>
                    <h3 className="text-gray-900 dark:text-white mb-1 truncate">{service.title}</h3>
                    <p className="text-sm text-gray-600 dark:text-gray-400 truncate">{service.plant}</p>
                  </div>
                  
                  <span className={`px-3 py-1 rounded-pill text-xs ${getServiceStatusColor(service.status)} flex-shrink-0`}>
                    {service.status === 'completed' ? '✓ Completado' :
                     service.status === 'in-progress' ? '⟳ En progreso' : '○ Pendiente'}
                  </span>
                </div>

                <div className="space-y-2 text-sm">
                  <div className="flex items-center gap-2 text-gray-600 dark:text-gray-400">
                    <MapPin className="w-4 h-4 flex-shrink-0" />
                    <span className="truncate">{service.address}</span>
                  </div>
                  
                  <div className="flex items-center gap-2 text-gray-600 dark:text-gray-400">
                    <Clock className="w-4 h-4 flex-shrink-0" />
                    <span>{service.startTime} - {service.endTime} ({service.estimatedHours}h)</span>
                  </div>

                  <div className="flex items-center gap-2 text-gray-600 dark:text-gray-400">
                    <Calendar className="w-4 h-4 flex-shrink-0" />
                    <span>{new Date(service.startDate).toLocaleDateString('es-ES')} - {service.shift === 'dia' ? '☀️ Día' : '🌙 Noche'}</span>
                  </div>
                </div>

                {service.assignedCrew ? (
                  <div className="mt-4 pt-4 border-t border-gray-200 dark:border-slate-700">
                    <div className="flex items-center gap-2">
                      <Users className="w-4 h-4 text-[#2563EB] flex-shrink-0" />
                      <span className="text-sm text-gray-700 dark:text-gray-300 truncate">
                        Asignado: {crews.find(c => c.id === service.assignedCrew)?.name}
                      </span>
                    </div>
                  </div>
                ) : (
                  <button className="mt-4 w-full py-2 bg-blue-50 dark:bg-blue-900/20 hover:bg-blue-100 dark:hover:bg-blue-900/30 text-[#2563EB] rounded-button transition-colors text-sm">
                    Asignar cuadrilla
                  </button>
                )}
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Create Crew Modal */}
      {showCreateModal && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
          <div className={`bg-[#1E293B] rounded-card w-full max-h-[90vh] overflow-y-auto shadow-barca-3 ${
            currentStep === 2 ? 'max-w-[95vw]' : 'max-w-3xl'
          }`}>
            {/* Header */}
            <div className="p-6 border-b border-slate-700 flex items-center gap-4">
              <div className="w-12 h-12 bg-[#14B8A6] rounded-card flex items-center justify-center">
                {currentStep === 1 ? <Calendar className="w-6 h-6 text-white" /> : <Users className="w-6 h-6 text-white" />}
              </div>
              <div className="flex-1">
                <h3 className="text-white text-xl">
                  {currentStep === 1 ? 'Configuración del Turno' : 'Armar Cuadrilla'}
                </h3>
                <p className="text-gray-400 text-sm">
                  {currentStep === 1 ? 'Paso 1 de 2: Define los requerimientos' : 'Paso 2 de 2: Asignación automática de personal'}
                </p>
              </div>
              {currentStep === 2 && (
                <button 
                  onClick={() => setCurrentStep(1)} 
                  className="px-3 py-1.5 bg-slate-700 hover:bg-slate-600 text-white rounded-button transition-colors text-sm"
                >
                  ← Atrás
                </button>
              )}
              <button onClick={() => {
                setShowCreateModal(false);
                setCurrentStep(1);
              }} className="p-2 hover:bg-slate-700 rounded-button transition-colors">
                <X className="w-5 h-5 text-gray-400" />
              </button>
            </div>
            
            {/* Step 1: Configuración del Turno */}
            {currentStep === 1 && (
            <>
            <div className="p-6 space-y-6">
              {/* Fecha y Hora */}
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <div>
                  <label className="block text-gray-300 text-sm mb-2">Fecha</label>
                  <div className="relative">
                    <Calendar className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-400" />
                    <input
                      type="date"
                      value={newCrewForm.date}
                      onChange={(e) => setNewCrewForm({...newCrewForm, date: e.target.value})}
                      className="w-full pl-11 pr-4 py-3 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-gray-300 text-sm mb-2">Hora Inicio</label>
                  <div className="relative">
                    <Clock className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-400" />
                    <input
                      type="time"
                      value={newCrewForm.startTime}
                      onChange={(e) => setNewCrewForm({...newCrewForm, startTime: e.target.value})}
                      className="w-full pl-11 pr-4 py-3 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                    />
                  </div>
                </div>
              </div>

              {/* Tipo de Turno */}
              <div>
                <label className="block text-gray-300 text-sm mb-3">Tipo de Turno</label>
                <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                  {/* Turno Diurno */}
                  <button
                    onClick={() => handleShiftChange('dia')}
                    className={`p-4 rounded-card border-2 transition-all ${
                      newCrewForm.shiftType === 'dia'
                        ? 'border-[#14B8A6] bg-[#14B8A6]/10'
                        : 'border-slate-700 bg-[#0F172A] hover:border-slate-600'
                    }`}
                  >
                    <Sun className={`w-8 h-8 mx-auto mb-2 ${
                      newCrewForm.shiftType === 'dia' ? 'text-[#14B8A6]' : 'text-gray-400'
                    }`} />
                    <p className={`text-center mb-1 ${
                      newCrewForm.shiftType === 'dia' ? 'text-[#14B8A6]' : 'text-white'
                    }`}>Turno Diurno</p>
                    <p className="text-gray-400 text-sm text-center">08:00 - 20:00</p>
                  </button>

                  {/* Turno Nocturno */}
                  <button
                    onClick={() => handleShiftChange('noche')}
                    className={`p-4 rounded-card border-2 transition-all ${
                      newCrewForm.shiftType === 'noche'
                        ? 'border-[#14B8A6] bg-[#14B8A6]/10'
                        : 'border-slate-700 bg-[#0F172A] hover:border-slate-600'
                    }`}
                  >
                    <Moon className={`w-8 h-8 mx-auto mb-2 ${
                      newCrewForm.shiftType === 'noche' ? 'text-[#14B8A6]' : 'text-gray-400'
                    }`} />
                    <p className={`text-center mb-1 ${
                      newCrewForm.shiftType === 'noche' ? 'text-[#14B8A6]' : 'text-white'
                    }`}>Turno Nocturno</p>
                    <p className="text-gray-400 text-sm text-center">20:00 - 08:00</p>
                  </button>

                  {/* Turno SPOT */}
                  <button
                    onClick={() => handleShiftChange('spot')}
                    className={`p-4 rounded-card border-2 transition-all ${
                      newCrewForm.shiftType === 'spot'
                        ? 'border-[#14B8A6] bg-[#14B8A6]/10'
                        : 'border-slate-700 bg-[#0F172A] hover:border-slate-600'
                    }`}
                  >
                    <Zap className={`w-8 h-8 mx-auto mb-2 ${
                      newCrewForm.shiftType === 'spot' ? 'text-[#14B8A6]' : 'text-gray-400'
                    }`} />
                    <p className={`text-center mb-1 ${
                      newCrewForm.shiftType === 'spot' ? 'text-[#14B8A6]' : 'text-white'
                    }`}>Turno SPOT</p>
                    <p className="text-gray-400 text-sm text-center">Hora manual</p>
                  </button>
                </div>
              </div>

              {/* Planta / Ubicación */}
              <div>
                <label className="block text-gray-300 text-sm mb-2">Planta / Ubicación</label>
                <div className="relative">
                  <MapPin className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-400" />
                  <select
                    value={newCrewForm.plant}
                    onChange={(e) => setNewCrewForm({...newCrewForm, plant: e.target.value})}
                    className="w-full pl-11 pr-10 py-3 bg-[#0F172A] border border-slate-700 rounded-input text-white focus:outline-none focus:ring-2 focus:ring-[#14B8A6] appearance-none"
                  >
                    <option value="">Selecciona una planta</option>
                    <option value="cmpc-laja">CMPC - LAJA</option>
                    <option value="cmpc-nacimiento">CMPC - NACIMIENTO</option>
                    <option value="arauco-horcones">ARAUCO - HORCONES</option>
                    <option value="arauco-valdivia">ARAUCO - VALDIVIA</option>
                    <option value="arauco-nueva-aldea">ARAUCO - NUEVA ALDEA</option>
                  </select>
                </div>
              </div>

              {/* Recursos Necesarios */}
              <div>
                <h4 className="text-white mb-4">Recursos Necesarios</h4>
                <div className="space-y-3">
                  {/* Conductores */}
                  <div className="flex items-center justify-between p-4 bg-[#1E3A8A]/10 border border-[#1E3A8A]/30 rounded-card">
                    <div className="flex items-center gap-3">
                      <div className="w-10 h-10 bg-[#1E3A8A] rounded-card flex items-center justify-center">
                        <Users className="w-5 h-5 text-white" />
                      </div>
                      <span className="text-white">Conductores</span>
                    </div>
                    <div className="flex items-center gap-3">
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, conductores: Math.max(0, newCrewForm.conductores - 1)})}
                        className="w-9 h-9 bg-slate-700 hover:bg-slate-600 rounded-button flex items-center justify-center transition-colors"
                      >
                        <Minus className="w-4 h-4 text-white" />
                      </button>
                      <span className="text-white text-xl w-8 text-center">{newCrewForm.conductores}</span>
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, conductores: newCrewForm.conductores + 1})}
                        className="w-9 h-9 bg-[#14B8A6] hover:bg-[#0F766E] rounded-button flex items-center justify-center transition-colors"
                      >
                        <Plus className="w-4 h-4 text-white" />
                      </button>
                    </div>
                  </div>

                  {/* Supervisores */}
                  <div className="flex items-center justify-between p-4 bg-purple-900/10 border border-purple-700/30 rounded-card">
                    <div className="flex items-center gap-3">
                      <div className="w-10 h-10 bg-purple-600 rounded-card flex items-center justify-center">
                        <Users className="w-5 h-5 text-white" />
                      </div>
                      <span className="text-white">Supervisores</span>
                    </div>
                    <div className="flex items-center gap-3">
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, supervisores: Math.max(0, newCrewForm.supervisores - 1)})}
                        className="w-9 h-9 bg-slate-700 hover:bg-slate-600 rounded-button flex items-center justify-center transition-colors"
                      >
                        <Minus className="w-4 h-4 text-white" />
                      </button>
                      <span className="text-white text-xl w-8 text-center">{newCrewForm.supervisores}</span>
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, supervisores: newCrewForm.supervisores + 1})}
                        className="w-9 h-9 bg-[#14B8A6] hover:bg-[#0F766E] rounded-button flex items-center justify-center transition-colors"
                      >
                        <Plus className="w-4 h-4 text-white" />
                      </button>
                    </div>
                  </div>

                  {/* Operarios */}
                  <div className="flex items-center justify-between p-4 bg-green-900/10 border border-green-700/30 rounded-card">
                    <div className="flex items-center gap-3">
                      <div className="w-10 h-10 bg-green-600 rounded-card flex items-center justify-center">
                        <Users className="w-5 h-5 text-white" />
                      </div>
                      <span className="text-white">Operarios</span>
                    </div>
                    <div className="flex items-center gap-3">
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, operarios: Math.max(0, newCrewForm.operarios - 1)})}
                        className="w-9 h-9 bg-slate-700 hover:bg-slate-600 rounded-button flex items-center justify-center transition-colors"
                      >
                        <Minus className="w-4 h-4 text-white" />
                      </button>
                      <span className="text-white text-xl w-8 text-center">{newCrewForm.operarios}</span>
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, operarios: newCrewForm.operarios + 1})}
                        className="w-9 h-9 bg-[#14B8A6] hover:bg-[#0F766E] rounded-button flex items-center justify-center transition-colors"
                      >
                        <Plus className="w-4 h-4 text-white" />
                      </button>
                    </div>
                  </div>

                  {/* Ayudantes */}
                  <div className="flex items-center justify-between p-4 bg-orange-900/10 border border-orange-700/30 rounded-card">
                    <div className="flex items-center gap-3">
                      <div className="w-10 h-10 bg-orange-600 rounded-card flex items-center justify-center">
                        <Users className="w-5 h-5 text-white" />
                      </div>
                      <span className="text-white">Ayudantes</span>
                    </div>
                    <div className="flex items-center gap-3">
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, ayudantes: Math.max(0, newCrewForm.ayudantes - 1)})}
                        className="w-9 h-9 bg-slate-700 hover:bg-slate-600 rounded-button flex items-center justify-center transition-colors"
                      >
                        <Minus className="w-4 h-4 text-white" />
                      </button>
                      <span className="text-white text-xl w-8 text-center">{newCrewForm.ayudantes}</span>
                      <button
                        onClick={() => setNewCrewForm({...newCrewForm, ayudantes: newCrewForm.ayudantes + 1})}
                        className="w-9 h-9 bg-[#14B8A6] hover:bg-[#0F766E] rounded-button flex items-center justify-center transition-colors"
                      >
                        <Plus className="w-4 h-4 text-white" />
                      </button>
                    </div>
                  </div>
                </div>
              </div>
            </div>

            {/* Footer Step 1 */}
            <div className="p-6 border-t border-slate-700 bg-[#0F172A]">
              <button 
                className="w-full py-3 bg-gradient-to-r from-[#14B8A6] to-[#2563EB] hover:from-[#0F766E] hover:to-[#1E40AF] text-white rounded-button transition-all shadow-barca-2 flex items-center justify-center gap-2"
                onClick={() => {
                  if (!newCrewForm.date || !newCrewForm.startTime || !newCrewForm.plant) {
                    toast.error('Completa todos los campos', {
                      description: 'Fecha, hora y planta son obligatorios',
                    });
                    return;
                  }
                  setCurrentStep(2);
                  toast.success('Configuración guardada', {
                    description: 'Generando cuadrilla con IA...',
                  });
                  // Auto-llenar después de un pequeño delay para que se vea la transición
                  setTimeout(() => {
                    autoFillCrew();
                  }, 500);
                }}
              >
                <span>Siguiente: Armar Cuadrilla</span>
                <ChevronRight className="w-5 h-5" />
              </button>
            </div>
            </>
          )}

          {/* Step 2: Armar Cuadrilla */}
          {currentStep === 2 && (
              <div className="grid grid-cols-12 gap-6 p-6 min-h-[80vh]">
                {/* Columna Izquierda: Trabajadores Disponibles */}
                <div className="col-span-12 lg:col-span-3 space-y-4">
                  <div>
                    <h4 className="text-white mb-3">Trabajadores Disponibles</h4>
                    
                    {/* Búsqueda */}
                    <div className="relative mb-3">
                      <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
                      <input
                        type="text"
                        value={searchWorker}
                        onChange={(e) => setSearchWorker(e.target.value)}
                        placeholder="Buscar por nombre o rol..."
                        className="w-full pl-10 pr-4 py-2 bg-[#0F172A] border border-slate-700 rounded-input text-white text-sm focus:outline-none focus:ring-2 focus:ring-[#14B8A6]"
                      />
                    </div>

                    {/* Filtros */}
                    <div className="flex gap-2 mb-4 overflow-x-auto pb-2">
                      <button
                        onClick={() => setWorkerFilter('todos')}
                        className={`px-3 py-1.5 rounded-pill text-xs whitespace-nowrap transition-all ${
                          workerFilter === 'todos'
                            ? 'bg-[#14B8A6] text-white'
                            : 'bg-slate-700 text-gray-300 hover:bg-slate-600'
                        }`}
                      >
                        Todos
                      </button>
                      <button
                        onClick={() => setWorkerFilter('conductores')}
                        className={`px-3 py-1.5 rounded-pill text-xs whitespace-nowrap transition-all ${
                          workerFilter === 'conductores'
                            ? 'bg-[#14B8A6] text-white'
                            : 'bg-slate-700 text-gray-300 hover:bg-slate-600'
                        }`}
                      >
                        Conductores
                      </button>
                      <button
                        onClick={() => setWorkerFilter('supervisores')}
                        className={`px-3 py-1.5 rounded-pill text-xs whitespace-nowrap transition-all ${
                          workerFilter === 'supervisores'
                            ? 'bg-[#14B8A6] text-white'
                            : 'bg-slate-700 text-gray-300 hover:bg-slate-600'
                        }`}
                      >
                        Supervisores
                      </button>
                      <button
                        onClick={() => setWorkerFilter('operarios')}
                        className={`px-3 py-1.5 rounded-pill text-xs whitespace-nowrap transition-all ${
                          workerFilter === 'operarios'
                            ? 'bg-[#14B8A6] text-white'
                            : 'bg-slate-700 text-gray-300 hover:bg-slate-600'
                        }`}
                      >
                        Operarios
                      </button>
                      <button
                        onClick={() => setWorkerFilter('ayudantes')}
                        className={`px-3 py-1.5 rounded-pill text-xs whitespace-nowrap transition-all ${
                          workerFilter === 'ayudantes'
                            ? 'bg-[#14B8A6] text-white'
                            : 'bg-slate-700 text-gray-300 hover:bg-slate-600'
                        }`}
                      >
                        Ayudantes
                      </button>
                    </div>
                  </div>

                  {/* Lista de Trabajadores */}
                  <div className="space-y-2 overflow-y-auto max-h-[60vh]">
                    {filteredWorkers.length === 0 ? (
                      <div className="text-center py-8">
                        <Users className="w-12 h-12 text-gray-600 mx-auto mb-2" />
                        <p className="text-gray-400 text-sm">No hay trabajadores disponibles</p>
                      </div>
                    ) : (
                      filteredWorkers.map(worker => (
                        <div
                          key={worker.id}
                          onClick={() => addWorkerToCrew(worker)}
                          className="bg-[#0F172A] border border-slate-700 rounded-card p-3 hover:border-[#14B8A6] transition-all cursor-pointer group"
                        >
                          <div className="flex items-start gap-3">
                            <div className={`w-10 h-10 rounded-full flex items-center justify-center text-white flex-shrink-0 ${
                              worker.role === 'chofer' ? 'bg-gradient-to-br from-blue-500 to-blue-700' :
                              worker.role === 'supervisor' ? 'bg-gradient-to-br from-purple-500 to-purple-700' :
                              worker.role === 'ayudante' ? 'bg-gradient-to-br from-orange-500 to-orange-700' :
                              'bg-gradient-to-br from-green-500 to-green-700'
                            }`}>
                              <span className="text-sm">{worker.avatar}</span>
                            </div>
                            <div className="flex-1 min-w-0">
                              <div className="flex items-center justify-between mb-1">
                                <p className="text-white text-sm truncate">{worker.name}</p>
                                {worker.matchScore && worker.matchScore >= 90 && (
                                  <span className="px-2 py-0.5 bg-green-500/20 text-green-400 rounded-pill text-xs flex-shrink-0 ml-2">
                                    {worker.matchScore}%
                                  </span>
                                )}
                              </div>
                              <p className="text-gray-400 text-xs capitalize mb-2">{
                                worker.role === 'chofer' ? 'Conductor' :
                                worker.role === 'supervisor' ? 'Supervisor' :
                                worker.role === 'ayudante' ? 'Ayudante' : 'Operario'
                              }</p>
                              <div className="flex items-center gap-2 text-xs text-gray-500 mb-2">
                                <span>💎 {worker.points} pts</span>
                                <span>•</span>
                                <span>⏱️ {worker.hoursWorked} hrs</span>
                              </div>
                              <div className="flex flex-wrap gap-1">
                                {worker.skills.slice(0, 2).map((skill, idx) => (
                                  <span
                                    key={idx}
                                    className="px-2 py-0.5 bg-slate-700 text-gray-300 rounded-pill text-xs"
                                  >
                                    {skill}
                                  </span>
                                ))}
                              </div>
                            </div>
                          </div>
                        </div>
                      ))
                    )}
                  </div>
                </div>

                {/* Columna Central: Configuración de Cuadrilla + Mapa */}
                <div className="col-span-12 lg:col-span-6 space-y-4">
                  {/* Configuración de Cuadrilla */}
                  <div className="bg-[#0F172A] border border-slate-700 rounded-card p-4">
                    <div className="flex items-center justify-between mb-4">
                      <h4 className="text-white">Configuración de Cuadrilla</h4>
                      <div className="flex items-center gap-2">
                        <span className="text-xs text-gray-400">
                          {new Date(newCrewForm.date).toLocaleDateString('es-ES')} • {newCrewForm.startTime}
                        </span>
                        <button
                          onClick={autoFillCrew}
                          className="px-3 py-1.5 bg-[#14B8A6] hover:bg-[#0F766E] text-white rounded-button transition-colors text-xs flex items-center gap-1"
                        >
                          <Zap className="w-3 h-3" />
                          Regenerar
                        </button>
                      </div>
                    </div>

                    <div className="grid grid-cols-2 gap-3">
                      {/* Conductores */}
                      <div className="bg-blue-900/10 border border-blue-700/30 rounded-card p-3">
                        <div className="flex items-center justify-between mb-2">
                          <span className="text-blue-400 text-sm">Conductores</span>
                          <span className="text-xs text-gray-400">
                            {selectedWorkers.conductores.length}/{newCrewForm.conductores}
                          </span>
                        </div>
                        <div className="space-y-2">
                          {Array.from({length: newCrewForm.conductores}).map((_, idx) => {
                            const worker = selectedWorkers.conductores[idx];
                            return (
                              <div key={idx} className={`p-2 rounded-button border ${
                                worker 
                                  ? 'bg-blue-600/20 border-blue-500' 
                                  : 'bg-slate-800 border-slate-700 border-dashed'
                              }`}>
                                {worker ? (
                                  <div className="flex items-center justify-between">
                                    <div className="flex items-center gap-2 min-w-0">
                                      <div className="w-6 h-6 bg-blue-600 rounded-full flex items-center justify-center text-white text-xs flex-shrink-0">
                                        {worker.avatar}
                                      </div>
                                      <span className="text-white text-xs truncate">{worker.name}</span>
                                    </div>
                                    <button
                                      onClick={() => removeWorkerFromCrew(worker.id, 'conductores')}
                                      className="p-1 hover:bg-red-500/20 rounded-button transition-colors flex-shrink-0"
                                    >
                                      <X className="w-3 h-3 text-red-400" />
                                    </button>
                                  </div>
                                ) : (
                                  <div className="text-center text-gray-500 text-xs">
                                    Vacante
                                  </div>
                                )}
                              </div>
                            );
                          })}
                        </div>
                      </div>

                      {/* Supervisores */}
                      <div className="bg-purple-900/10 border border-purple-700/30 rounded-card p-3">
                        <div className="flex items-center justify-between mb-2">
                          <span className="text-purple-400 text-sm">Supervisores</span>
                          <span className="text-xs text-gray-400">
                            {selectedWorkers.supervisores.length}/{newCrewForm.supervisores}
                          </span>
                        </div>
                        <div className="space-y-2">
                          {Array.from({length: newCrewForm.supervisores}).map((_, idx) => {
                            const worker = selectedWorkers.supervisores[idx];
                            return (
                              <div key={idx} className={`p-2 rounded-button border ${
                                worker 
                                  ? 'bg-purple-600/20 border-purple-500' 
                                  : 'bg-slate-800 border-slate-700 border-dashed'
                              }`}>
                                {worker ? (
                                  <div className="flex items-center justify-between">
                                    <div className="flex items-center gap-2 min-w-0">
                                      <div className="w-6 h-6 bg-purple-600 rounded-full flex items-center justify-center text-white text-xs flex-shrink-0">
                                        {worker.avatar}
                                      </div>
                                      <span className="text-white text-xs truncate">{worker.name}</span>
                                    </div>
                                    <button
                                      onClick={() => removeWorkerFromCrew(worker.id, 'supervisores')}
                                      className="p-1 hover:bg-red-500/20 rounded-button transition-colors flex-shrink-0"
                                    >
                                      <X className="w-3 h-3 text-red-400" />
                                    </button>
                                  </div>
                                ) : (
                                  <div className="text-center text-gray-500 text-xs">
                                    Vacante
                                  </div>
                                )}
                              </div>
                            );
                          })}
                        </div>
                      </div>

                      {/* Operarios */}
                      <div className="bg-green-900/10 border border-green-700/30 rounded-card p-3">
                        <div className="flex items-center justify-between mb-2">
                          <span className="text-green-400 text-sm">Operarios</span>
                          <span className="text-xs text-gray-400">
                            {selectedWorkers.operarios.length}/{newCrewForm.operarios}
                          </span>
                        </div>
                        <div className="space-y-2">
                          {Array.from({length: newCrewForm.operarios}).map((_, idx) => {
                            const worker = selectedWorkers.operarios[idx];
                            return (
                              <div key={idx} className={`p-2 rounded-button border ${
                                worker 
                                  ? 'bg-green-600/20 border-green-500' 
                                  : 'bg-slate-800 border-slate-700 border-dashed'
                              }`}>
                                {worker ? (
                                  <div className="flex items-center justify-between">
                                    <div className="flex items-center gap-2 min-w-0">
                                      <div className="w-6 h-6 bg-green-600 rounded-full flex items-center justify-center text-white text-xs flex-shrink-0">
                                        {worker.avatar}
                                      </div>
                                      <span className="text-white text-xs truncate">{worker.name}</span>
                                    </div>
                                    <button
                                      onClick={() => removeWorkerFromCrew(worker.id, 'operarios')}
                                      className="p-1 hover:bg-red-500/20 rounded-button transition-colors flex-shrink-0"
                                    >
                                      <X className="w-3 h-3 text-red-400" />
                                    </button>
                                  </div>
                                ) : (
                                  <div className="text-center text-gray-500 text-xs">
                                    Vacante
                                  </div>
                                )}
                              </div>
                            );
                          })}
                        </div>
                      </div>

                      {/* Ayudantes */}
                      <div className="bg-orange-900/10 border border-orange-700/30 rounded-card p-3">
                        <div className="flex items-center justify-between mb-2">
                          <span className="text-orange-400 text-sm">Ayudantes</span>
                          <span className="text-xs text-gray-400">
                            {selectedWorkers.ayudantes.length}/{newCrewForm.ayudantes}
                          </span>
                        </div>
                        <div className="space-y-2">
                          {Array.from({length: newCrewForm.ayudantes}).map((_, idx) => {
                            const worker = selectedWorkers.ayudantes[idx];
                            return (
                              <div key={idx} className={`p-2 rounded-button border ${
                                worker 
                                  ? 'bg-orange-600/20 border-orange-500' 
                                  : 'bg-slate-800 border-slate-700 border-dashed'
                              }`}>
                                {worker ? (
                                  <div className="flex items-center justify-between">
                                    <div className="flex items-center gap-2 min-w-0">
                                      <div className="w-6 h-6 bg-orange-600 rounded-full flex items-center justify-center text-white text-xs flex-shrink-0">
                                        {worker.avatar}
                                      </div>
                                      <span className="text-white text-xs truncate">{worker.name}</span>
                                    </div>
                                    <button
                                      onClick={() => removeWorkerFromCrew(worker.id, 'ayudantes')}
                                      className="p-1 hover:bg-red-500/20 rounded-button transition-colors flex-shrink-0"
                                    >
                                      <X className="w-3 h-3 text-red-400" />
                                    </button>
                                  </div>
                                ) : (
                                  <div className="text-center text-gray-500 text-xs">
                                    Vacante
                                  </div>
                                )}
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    </div>
                  </div>

                  {/* Mapa de Ruta Optimizada */}
                  <div className="bg-[#0F172A] border border-slate-700 rounded-card p-4">
                    <h4 className="text-white mb-3 flex items-center gap-2">
                      <MapIcon className="w-5 h-5 text-[#14B8A6]" />
                      Mapa de Ruta Optimizada
                    </h4>
                    <div className="relative h-[300px] bg-slate-800 rounded-button overflow-hidden">
                      {/* Simulated Map */}
                      <div className="absolute inset-0 flex items-center justify-center">
                        <div className="text-center">
                          <MapIcon className="w-16 h-16 text-gray-600 mx-auto mb-2" />
                          <p className="text-gray-400 text-sm">Ruta optimizada para recoger personal</p>
                          <p className="text-gray-500 text-xs mt-1">
                            {route.workers.length} puntos de recogida
                          </p>
                        </div>
                      </div>

                      {/* Route Line Simulation */}
                      {route.workers.length > 0 && (
                        <>
                          <svg className="absolute inset-0 w-full h-full pointer-events-none">
                            <path
                              d="M 50 250 Q 100 200, 150 150 T 250 100 T 350 80"
                              stroke="#14B8A6"
                              strokeWidth="3"
                              fill="none"
                              strokeDasharray="5,5"
                            />
                          </svg>
                          
                          {/* Markers */}
                          <div className="absolute top-[60%] left-[10%] w-8 h-8 bg-green-500 rounded-full flex items-center justify-center text-white text-xs border-2 border-white shadow-lg">
                            1
                          </div>
                          <div className="absolute top-[40%] left-[30%] w-8 h-8 bg-green-500 rounded-full flex items-center justify-center text-white text-xs border-2 border-white shadow-lg">
                            2
                          </div>
                          <div className="absolute top-[25%] right-[30%] w-8 h-8 bg-[#14B8A6] rounded-full flex items-center justify-center text-white text-xs border-2 border-white shadow-lg animate-pulse">
                            ✓
                          </div>
                        </>
                      )}
                    </div>
                  </div>
                </div>

                {/* Columna Derecha: Ruta Optimizada */}
                <div className="col-span-12 lg:col-span-3 space-y-4">
                  <div className="bg-[#0F172A] border border-slate-700 rounded-card p-4">
                    <h4 className="text-white mb-4 flex items-center gap-2">
                      <Navigation className="w-5 h-5 text-[#14B8A6]" />
                      Ruta Optimizada
                    </h4>

                    {/* Stats */}
                    <div className="grid grid-cols-2 gap-3 mb-4">
                      <div className="bg-blue-900/10 border border-blue-700/30 rounded-card p-3">
                        <p className="text-gray-400 text-xs mb-1">Distancia</p>
                        <p className="text-white text-lg">{route.totalDistance.toFixed(1)} km</p>
                      </div>
                      <div className="bg-purple-900/10 border border-purple-700/30 rounded-card p-3">
                        <p className="text-gray-400 text-xs mb-1">Tiempo Est.</p>
                        <p className="text-white text-lg">{route.estimatedTime} min</p>
                      </div>
                    </div>

                    {/* Puntos de Recogida */}
                    <div>
                      <p className="text-gray-400 text-sm mb-3">Puntos de Recogida</p>
                      <div className="space-y-2">
                        {route.workers.length === 0 ? (
                          <div className="text-center py-4">
                            <p className="text-gray-500 text-xs">Selecciona personal para calcular la ruta</p>
                          </div>
                        ) : (
                          <>
                            {route.workers.map((worker, idx) => (
                              <div key={worker.id} className="flex items-start gap-3 p-2 bg-slate-800 rounded-button">
                                <div className="w-6 h-6 bg-[#14B8A6] rounded-full flex items-center justify-center text-white text-xs flex-shrink-0">
                                  {idx + 1}
                                </div>
                                <div className="flex-1 min-w-0">
                                  <p className="text-white text-sm truncate">{worker.name}</p>
                                  <p className="text-gray-400 text-xs">{worker.location}</p>
                                  <p className="text-gray-500 text-xs">{worker.distance?.toFixed(1)} km</p>
                                </div>
                              </div>
                            ))}
                            <div className="flex items-start gap-3 p-2 bg-green-900/20 border border-green-700/30 rounded-button">
                              <div className="w-6 h-6 bg-green-500 rounded-full flex items-center justify-center text-white text-xs flex-shrink-0">
                                ✓
                              </div>
                              <div className="flex-1">
                                <p className="text-white text-sm">Planta Destino</p>
                                <p className="text-gray-400 text-xs capitalize">{newCrewForm.plant.replace('-', ' ')}</p>
                              </div>
                            </div>
                          </>
                        )}
                      </div>
                    </div>
                  </div>

                  {/* Botón Confirmar */}
                  <button
                    onClick={() => {
                      const totalSelected = 
                        selectedWorkers.conductores.length +
                        selectedWorkers.supervisores.length +
                        selectedWorkers.operarios.length +
                        selectedWorkers.ayudantes.length;
                      
                      const totalNeeded = 
                        newCrewForm.conductores +
                        newCrewForm.supervisores +
                        newCrewForm.operarios +
                        newCrewForm.ayudantes;

                      if (totalSelected < totalNeeded) {
                        toast.error('Cuadrilla incompleta', {
                          description: `Faltan ${totalNeeded - totalSelected} trabajadores`,
                        });
                        return;
                      }

                      if (selectedWorkers.conductores.length === 0) {
                        toast.error('Se requiere conductor', {
                          description: 'La cuadrilla no puede salir sin conductor',
                        });
                        return;
                      }

                      toast.success('¡Cuadrilla creada!', {
                        description: `${totalSelected} trabajadores asignados`,
                      });
                      
                      // Reset y cerrar
                      setTimeout(() => {
                        setShowCreateModal(false);
                        setCurrentStep(1);
                        setSelectedWorkers({
                          conductores: [],
                          supervisores: [],
                          operarios: [],
                          ayudantes: [],
                        });
                      }, 1500);
                    }}
                    className="w-full py-3 bg-gradient-to-r from-[#14B8A6] to-[#2563EB] hover:from-[#0F766E] hover:to-[#1E40AF] text-white rounded-button transition-all shadow-barca-2 flex items-center justify-center gap-2"
                  >
                    <CheckCircle className="w-5 h-5" />
                    <span>Confirmar Cuadrilla</span>
                  </button>
                </div>
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
}