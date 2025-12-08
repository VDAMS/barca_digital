import { useState, useMemo } from 'react';
import { 
  Users, Clock, MapPin, Award, TrendingUp, Zap, Send, CheckCircle, 
  XCircle, AlertTriangle, PhoneCall, MessageSquare, Navigation, Calendar,
  Filter, Search, X, ChevronRight, Star, ThumbsUp, Battery, AlertCircle
} from 'lucide-react';
import { motion, AnimatePresence } from 'motion/react';

// ============================================================================
// TIPOS Y ESTRUCTURAS DE DATOS
// ============================================================================

interface Certification {
  name: string;
  expiryDate: string;
  status: 'valid' | 'expiring-soon' | 'expired';
}

interface WorkerAvailability {
  id: string;
  name: string;
  avatar: string;
  role: 'supervisor' | 'chofer' | 'operario';
  phone: string;
  
  // Ubicación
  location: string;
  distanceToPlant?: number; // en km
  
  // Certificaciones
  certifications: Certification[];
  
  // Experiencia
  experienceWithClient: number; // número de servicios previos
  lastWorkedAtPlant?: string; // fecha ISO
  rating: number; // 1-5
  
  // Disponibilidad y restricciones
  status: 'available' | 'assigned' | 'on-leave' | 'blocked';
  currentAssignment?: string;
  hoursThisWeek: number; // horas trabajadas esta semana
  lastShiftEnd?: string; // timestamp último turno
  consecutiveDays: number; // días consecutivos trabajados
  
  // Preferencias del cliente
  preferredByClient: boolean;
  blacklistedByClient: boolean;
  
  // Skills específicos
  skills: string[];
}

interface UrgentRequest {
  id: string;
  type: 'spot' | 'replacement';
  client: string;
  plant: string;
  plantLocation: { lat: number; lng: number };
  requiredRole: 'supervisor' | 'chofer' | 'operario';
  requiredCertifications: string[];
  shift: 'dia' | 'noche';
  startDateTime: string;
  estimatedHours: number;
  priority: 'critical' | 'high' | 'medium';
  reason?: string; // razón del reemplazo
  createdAt: string;
  timeToResolve: number; // minutos restantes
}

interface MatchScore {
  worker: WorkerAvailability;
  totalScore: number; // 0-100
  breakdown: {
    availability: number; // 0-25
    experience: number; // 0-25
    certifications: number; // 0-20
    location: number; // 0-15
    clientPreference: number; // 0-15
  };
  alerts: string[];
  canAssign: boolean;
  blockingReasons: string[];
}

// ============================================================================
// DATOS MOCK REALISTAS
// ============================================================================

const mockWorkers: WorkerAvailability[] = [
  {
    id: 'w1',
    name: 'María Contreras',
    avatar: 'MC',
    role: 'operario',
    phone: '+56 9 8234 5671',
    location: 'Los Ángeles',
    distanceToPlant: 12,
    certifications: [
      { name: 'Trabajo en Altura', expiryDate: '2025-06-15', status: 'valid' },
      { name: 'Espacios Confinados', expiryDate: '2025-03-20', status: 'expiring-soon' },
    ],
    experienceWithClient: 23,
    lastWorkedAtPlant: '2024-11-28',
    rating: 4.8,
    status: 'available',
    hoursThisWeek: 32,
    lastShiftEnd: '2024-12-02T22:00:00',
    consecutiveDays: 4,
    preferredByClient: true,
    blacklistedByClient: false,
    skills: ['Apoyo Operativo', 'Mantenimiento', 'Calidad'],
  },
  {
    id: 'w2',
    name: 'Carlos Muñoz',
    avatar: 'CM',
    role: 'operario',
    phone: '+56 9 8234 5672',
    location: 'Concepción',
    distanceToPlant: 45,
    certifications: [
      { name: 'Trabajo en Altura', expiryDate: '2025-08-10', status: 'valid' },
      { name: 'Manejo de Químicos', expiryDate: '2025-05-12', status: 'valid' },
    ],
    experienceWithClient: 8,
    rating: 4.2,
    status: 'available',
    hoursThisWeek: 28,
    lastShiftEnd: '2024-12-02T18:00:00',
    consecutiveDays: 3,
    preferredByClient: false,
    blacklistedByClient: false,
    skills: ['Producción', 'Descarga', 'Limpieza'],
  },
  {
    id: 'w3',
    name: 'Ana Sepúlveda',
    avatar: 'AS',
    role: 'operario',
    phone: '+56 9 8234 5673',
    location: 'Laja',
    distanceToPlant: 8,
    certifications: [
      { name: 'Trabajo en Altura', expiryDate: '2025-09-30', status: 'valid' },
      { name: 'Espacios Confinados', expiryDate: '2025-07-18', status: 'valid' },
      { name: 'Primeros Auxilios', expiryDate: '2025-04-22', status: 'valid' },
    ],
    experienceWithClient: 34,
    lastWorkedAtPlant: '2024-11-30',
    rating: 4.9,
    status: 'available',
    hoursThisWeek: 20,
    lastShiftEnd: '2024-12-01T14:00:00',
    consecutiveDays: 2,
    preferredByClient: true,
    blacklistedByClient: false,
    skills: ['Apoyo Operativo', 'Calidad', 'Supervisión Básica'],
  },
  {
    id: 'w4',
    name: 'Roberto Fuentes',
    avatar: 'RF',
    role: 'operario',
    phone: '+56 9 8234 5674',
    location: 'Nacimiento',
    distanceToPlant: 25,
    certifications: [
      { name: 'Trabajo en Altura', expiryDate: '2024-12-15', status: 'expiring-soon' },
    ],
    experienceWithClient: 2,
    rating: 3.8,
    status: 'available',
    hoursThisWeek: 40,
    lastShiftEnd: '2024-12-03T06:00:00',
    consecutiveDays: 5,
    preferredByClient: false,
    blacklistedByClient: false,
    skills: ['Apoyo Operativo', 'Mantenimiento'],
  },
  {
    id: 'w5',
    name: 'Luis Rojas',
    avatar: 'LR',
    role: 'operario',
    phone: '+56 9 8234 5675',
    location: 'Los Ángeles',
    distanceToPlant: 15,
    certifications: [
      { name: 'Manejo de Grúas', expiryDate: '2025-11-05', status: 'valid' },
    ],
    experienceWithClient: 12,
    rating: 4.5,
    status: 'assigned',
    currentAssignment: 'CMPC Nacimiento - Turno día',
    hoursThisWeek: 36,
    lastShiftEnd: '2024-12-02T22:00:00',
    consecutiveDays: 4,
    preferredByClient: false,
    blacklistedByClient: false,
    skills: ['Producción', 'Descarga', 'Operación de Equipos'],
  },
  {
    id: 'w6',
    name: 'Patricia Vega',
    avatar: 'PV',
    role: 'operario',
    phone: '+56 9 8234 5676',
    location: 'Laja',
    distanceToPlant: 6,
    certifications: [
      { name: 'Trabajo en Altura', expiryDate: '2025-12-01', status: 'valid' },
      { name: 'Espacios Confinados', expiryDate: '2025-10-15', status: 'valid' },
    ],
    experienceWithClient: 45,
    lastWorkedAtPlant: '2024-12-01',
    rating: 5.0,
    status: 'available',
    hoursThisWeek: 8,
    lastShiftEnd: '2024-12-02T14:00:00',
    consecutiveDays: 1,
    preferredByClient: true,
    blacklistedByClient: false,
    skills: ['Apoyo Operativo', 'Calidad', 'Mantenimiento', 'Capacitación'],
  },
];

const mockUrgentRequests: UrgentRequest[] = [
  {
    id: 'ur1',
    type: 'spot',
    client: 'CMPC',
    plant: 'CMPC Laja',
    plantLocation: { lat: -37.2833, lng: -72.7167 },
    requiredRole: 'operario',
    requiredCertifications: ['Trabajo en Altura', 'Espacios Confinados'],
    shift: 'noche',
    startDateTime: '2024-12-03T22:00:00',
    estimatedHours: 8,
    priority: 'critical',
    reason: 'Servicio urgente solicitado por cliente',
    createdAt: '2024-12-03T17:45:00',
    timeToResolve: 125, // ~2 horas
  },
  {
    id: 'ur2',
    type: 'replacement',
    client: 'CMPC',
    plant: 'CMPC Nacimiento',
    plantLocation: { lat: -37.5019, lng: -72.6736 },
    requiredRole: 'operario',
    requiredCertifications: ['Trabajo en Altura'],
    shift: 'dia',
    startDateTime: '2024-12-04T08:00:00',
    estimatedHours: 8,
    priority: 'high',
    reason: 'Juan Pérez - Licencia médica',
    createdAt: '2024-12-03T16:20:00',
    timeToResolve: 210, // ~3.5 horas
  },
];

// ============================================================================
// ALGORITMO DE MATCHING
// ============================================================================

const calculateMatchScore = (
  worker: WorkerAvailability,
  request: UrgentRequest
): MatchScore => {
  const breakdown = {
    availability: 0,
    experience: 0,
    certifications: 0,
    location: 0,
    clientPreference: 0,
  };
  
  const alerts: string[] = [];
  const blockingReasons: string[] = [];
  
  // ===== DISPONIBILIDAD (0-25 puntos) =====
  if (worker.status === 'available') {
    breakdown.availability = 25;
  } else if (worker.status === 'assigned') {
    blockingReasons.push('Ya está asignado a otro servicio');
  } else if (worker.status === 'on-leave') {
    blockingReasons.push('Está con licencia/vacaciones');
  } else if (worker.status === 'blocked') {
    blockingReasons.push('Bloqueado por restricciones');
  }
  
  // Restricción 45h semanales
  const hoursAfterAssignment = worker.hoursThisWeek + request.estimatedHours;
  if (hoursAfterAssignment > 45) {
    blockingReasons.push(`Excedería 45h semanales (${hoursAfterAssignment}h)`);
    breakdown.availability = 0;
  } else if (hoursAfterAssignment > 40) {
    alerts.push(`Cerca del límite (${hoursAfterAssignment}h/45h)`);
    breakdown.availability *= 0.7;
  }
  
  // Restricción 12h descanso
  if (worker.lastShiftEnd) {
    const lastShift = new Date(worker.lastShiftEnd);
    const nextShift = new Date(request.startDateTime);
    const hoursSinceLastShift = (nextShift.getTime() - lastShift.getTime()) / (1000 * 60 * 60);
    
    if (hoursSinceLastShift < 12) {
      blockingReasons.push(`Requiere descanso (solo ${hoursSinceLastShift.toFixed(1)}h desde último turno)`);
      breakdown.availability = 0;
    }
  }
  
  // Días consecutivos
  if (worker.consecutiveDays >= 6) {
    alerts.push(`${worker.consecutiveDays} días consecutivos trabajados`);
    breakdown.availability *= 0.8;
  }
  
  // ===== EXPERIENCIA (0-25 puntos) =====
  if (worker.experienceWithClient > 30) {
    breakdown.experience = 25;
  } else if (worker.experienceWithClient > 15) {
    breakdown.experience = 20;
  } else if (worker.experienceWithClient > 5) {
    breakdown.experience = 15;
  } else {
    breakdown.experience = 10;
  }
  
  // Bonus por haber trabajado recientemente en la planta
  if (worker.lastWorkedAtPlant) {
    const lastWorked = new Date(worker.lastWorkedAtPlant);
    const daysSince = (Date.now() - lastWorked.getTime()) / (1000 * 60 * 60 * 24);
    if (daysSince <= 7) {
      breakdown.experience += 5;
    }
  }
  
  // Rating del trabajador
  breakdown.experience += worker.rating;
  breakdown.experience = Math.min(breakdown.experience, 25);
  
  // ===== CERTIFICACIONES (0-20 puntos) =====
  const hasAllCerts = request.requiredCertifications.every(reqCert =>
    worker.certifications.some(cert => 
      cert.name === reqCert && cert.status !== 'expired'
    )
  );
  
  if (!hasAllCerts) {
    const missingCerts = request.requiredCertifications.filter(reqCert =>
      !worker.certifications.some(cert => cert.name === reqCert && cert.status !== 'expired')
    );
    blockingReasons.push(`Falta certificación: ${missingCerts.join(', ')}`);
  } else {
    breakdown.certifications = 20;
    
    // Check certificaciones por expirar
    const expiringCerts = worker.certifications.filter(cert => cert.status === 'expiring-soon');
    if (expiringCerts.length > 0) {
      alerts.push(`Certificación por vencer: ${expiringCerts[0].name}`);
    }
  }
  
  // ===== UBICACIÓN (0-15 puntos) =====
  if (worker.distanceToPlant !== undefined) {
    if (worker.distanceToPlant <= 10) {
      breakdown.location = 15;
    } else if (worker.distanceToPlant <= 20) {
      breakdown.location = 12;
    } else if (worker.distanceToPlant <= 40) {
      breakdown.location = 8;
    } else {
      breakdown.location = 5;
      alerts.push(`Lejos de la planta (${worker.distanceToPlant}km)`);
    }
  }
  
  // ===== PREFERENCIA DEL CLIENTE (0-15 puntos) =====
  if (worker.blacklistedByClient) {
    blockingReasons.push('No autorizado por cliente');
  } else if (worker.preferredByClient) {
    breakdown.clientPreference = 15;
  } else {
    breakdown.clientPreference = 7;
  }
  
  // ===== CÁLCULO TOTAL =====
  const totalScore = 
    breakdown.availability +
    breakdown.experience +
    breakdown.certifications +
    breakdown.location +
    breakdown.clientPreference;
  
  const canAssign = blockingReasons.length === 0;
  
  return {
    worker,
    totalScore: Math.round(totalScore),
    breakdown,
    alerts,
    canAssign,
    blockingReasons,
  };
};

// ============================================================================
// COMPONENTE PRINCIPAL
// ============================================================================

export function ReplacementEngine() {
  const [selectedRequest, setSelectedRequest] = useState<UrgentRequest | null>(
    mockUrgentRequests[0]
  );
  const [searchTerm, setSearchTerm] = useState('');
  const [filterRole, setFilterRole] = useState<'all' | 'supervisor' | 'chofer' | 'operario'>('all');
  const [notificationSent, setNotificationSent] = useState<string[]>([]);
  const [confirmedWorker, setConfirmedWorker] = useState<string | null>(null);
  
  // Calcular matches
  const matches = useMemo(() => {
    if (!selectedRequest) return [];
    
    let filteredWorkers = mockWorkers;
    
    // Filtrar por rol del request
    filteredWorkers = filteredWorkers.filter(w => w.role === selectedRequest.requiredRole);
    
    // Filtrar por búsqueda
    if (searchTerm) {
      filteredWorkers = filteredWorkers.filter(w =>
        w.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
        w.location.toLowerCase().includes(searchTerm.toLowerCase())
      );
    }
    
    // Calcular scores
    const scored = filteredWorkers.map(worker => 
      calculateMatchScore(worker, selectedRequest)
    );
    
    // Ordenar: primero los que pueden ser asignados, luego por score
    return scored.sort((a, b) => {
      if (a.canAssign && !b.canAssign) return -1;
      if (!a.canAssign && b.canAssign) return 1;
      return b.totalScore - a.totalScore;
    });
  }, [selectedRequest, searchTerm, filterRole]);
  
  const topCandidates = matches.filter(m => m.canAssign).slice(0, 5);
  
  const handleNotifyWorker = (workerId: string) => {
    setNotificationSent(prev => [...prev, workerId]);
    
    // Simular confirmación después de 2 segundos
    setTimeout(() => {
      if (Math.random() > 0.3) {
        setConfirmedWorker(workerId);
      }
    }, 2000);
  };
  
  const handleNotifyAll = () => {
    const ids = topCandidates.map(m => m.worker.id);
    setNotificationSent(ids);
    
    // Simular que el primero confirma
    setTimeout(() => {
      setConfirmedWorker(ids[0]);
    }, 3000);
  };
  
  const handleAssign = () => {
    // Aquí iría la lógica de asignación real
    alert(`✅ ${confirmedWorker ? mockWorkers.find(w => w.id === confirmedWorker)?.name : ''} asignado correctamente`);
    setConfirmedWorker(null);
    setNotificationSent([]);
  };
  
  if (!selectedRequest) {
    return <div>No hay solicitudes urgentes</div>;
  }
  
  return (
    <div className="space-y-6">
      {/* Header */}
      <div>
        <div className="flex items-center gap-2 mb-2">
          <Zap className="w-6 h-6" style={{ color: 'var(--barca-teal)' }} />
          <h2>Motor de Reemplazos Inteligente</h2>
        </div>
        <p className="text-gray-600 dark:text-gray-400">
          Sistema automático de sugerencia de reemplazos para servicios SPOT y ausencias
        </p>
      </div>
      
      {/* Solicitudes Urgentes */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        {mockUrgentRequests.map(request => (
          <motion.div
            key={request.id}
            layout
            onClick={() => setSelectedRequest(request)}
            className={`rounded-card shadow-barca-1 p-4 cursor-pointer transition-all ${
              selectedRequest?.id === request.id
                ? 'ring-2 ring-[var(--barca-blue)] bg-blue-50 dark:bg-blue-950/20'
                : 'bg-white dark:bg-slate-800 hover:shadow-barca-2'
            }`}
          >
            <div className="flex items-start justify-between mb-3">
              <div className="flex items-center gap-3">
                <div className={`w-12 h-12 rounded-full flex items-center justify-center ${
                  request.priority === 'critical'
                    ? 'bg-red-100 dark:bg-red-950/30'
                    : 'bg-orange-100 dark:bg-orange-950/30'
                }`}>
                  {request.type === 'spot' ? (
                    <Zap className={`w-6 h-6 ${
                      request.priority === 'critical' ? 'text-red-600' : 'text-orange-600'
                    }`} />
                  ) : (
                    <Users className={`w-6 h-6 ${
                      request.priority === 'critical' ? 'text-red-600' : 'text-orange-600'
                    }`} />
                  )}
                </div>
                
                <div>
                  <div className="flex items-center gap-2 mb-1">
                    <span className={`px-3 py-0.5 rounded-pill text-xs ${
                      request.type === 'spot'
                        ? 'bg-purple-100 dark:bg-purple-950/30 text-purple-700 dark:text-purple-300'
                        : 'bg-blue-100 dark:bg-blue-950/30 text-blue-700 dark:text-blue-300'
                    }`}>
                      {request.type === 'spot' ? 'SPOT' : 'Reemplazo'}
                    </span>
                    <span className={`px-3 py-0.5 rounded-pill text-xs ${
                      request.priority === 'critical'
                        ? 'bg-red-100 dark:bg-red-950/30 text-red-700 dark:text-red-300'
                        : 'bg-orange-100 dark:bg-orange-950/30 text-orange-700 dark:text-orange-300'
                    }`}>
                      {request.priority === 'critical' ? 'Crítico' : 'Alta'}
                    </span>
                  </div>
                  <h3 className="text-sm">{request.plant}</h3>
                  <p className="text-xs text-gray-600 dark:text-gray-400">{request.client}</p>
                </div>
              </div>
              
              <div className="text-right">
                <div className="flex items-center gap-1 text-red-600 dark:text-red-400 mb-1">
                  <Clock className="w-4 h-4" />
                  <span className="text-sm">{Math.floor(request.timeToResolve / 60)}h {request.timeToResolve % 60}m</span>
                </div>
                <p className="text-xs text-gray-500">para resolver</p>
              </div>
            </div>
            
            <div className="grid grid-cols-2 gap-3 text-xs">
              <div className="flex items-center gap-2 text-gray-600 dark:text-gray-400">
                <Users className="w-4 h-4" />
                <span className="capitalize">{request.requiredRole}</span>
              </div>
              <div className="flex items-center gap-2 text-gray-600 dark:text-gray-400">
                <Calendar className="w-4 h-4" />
                <span className="capitalize">Turno {request.shift}</span>
              </div>
              <div className="flex items-center gap-2 text-gray-600 dark:text-gray-400">
                <Clock className="w-4 h-4" />
                <span>{request.estimatedHours}h</span>
              </div>
              {request.reason && (
                <div className="col-span-2 flex items-center gap-2 text-gray-600 dark:text-gray-400">
                  <AlertCircle className="w-4 h-4" />
                  <span>{request.reason}</span>
                </div>
              )}
            </div>
          </motion.div>
        ))}
      </div>
      
      {/* Top Candidates Section */}
      {confirmedWorker ? (
        <motion.div
          initial={{ opacity: 0, scale: 0.95 }}
          animate={{ opacity: 1, scale: 1 }}
          className="rounded-card shadow-barca-2 p-6 bg-gradient-to-br from-green-50 to-teal-50 dark:from-green-950/20 dark:to-teal-950/20 border-2 border-green-500"
        >
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-4">
              <div className="w-16 h-16 rounded-full bg-green-500 flex items-center justify-center">
                <CheckCircle className="w-8 h-8 text-white" />
              </div>
              <div>
                <h3 className="text-xl mb-1">¡Trabajador Confirmado!</h3>
                <p className="text-gray-600 dark:text-gray-400">
                  {mockWorkers.find(w => w.id === confirmedWorker)?.name} ha aceptado el servicio
                </p>
              </div>
            </div>
            <button
              onClick={handleAssign}
              className="px-6 py-3 rounded-button shadow-barca-1 transition-all hover:shadow-barca-2"
              style={{ backgroundColor: 'var(--barca-blue)', color: 'white' }}
            >
              Asignar Definitivamente
            </button>
          </div>
        </motion.div>
      ) : (
        <div className="rounded-card shadow-barca-1 p-6 bg-white dark:bg-slate-800">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="mb-1">Top 5 Candidatos Sugeridos</h3>
              <p className="text-sm text-gray-600 dark:text-gray-400">
                Ordenados por compatibilidad con el servicio
              </p>
            </div>
            
            {topCandidates.length > 0 && (
              <button
                onClick={handleNotifyAll}
                disabled={notificationSent.length > 0}
                className="px-6 py-2.5 rounded-button shadow-barca-1 transition-all hover:shadow-barca-2 disabled:opacity-50 disabled:cursor-not-allowed flex items-center gap-2"
                style={{ 
                  backgroundColor: notificationSent.length > 0 ? 'var(--barca-gray-dark)' : 'var(--barca-teal)',
                  color: 'white'
                }}
              >
                <Send className="w-4 h-4" />
                {notificationSent.length > 0 ? 'Notificaciones Enviadas' : 'Notificar a Todos'}
              </button>
            )}
          </div>
          
          {topCandidates.length === 0 ? (
            <div className="text-center py-8 text-gray-500">
              <AlertTriangle className="w-12 h-12 mx-auto mb-3 opacity-50" />
              <p>No hay candidatos disponibles que cumplan todos los requisitos</p>
            </div>
          ) : (
            <div className="space-y-3">
              {topCandidates.map((match, index) => (
                <MatchCard
                  key={match.worker.id}
                  match={match}
                  rank={index + 1}
                  isNotified={notificationSent.includes(match.worker.id)}
                  onNotify={() => handleNotifyWorker(match.worker.id)}
                />
              ))}
            </div>
          )}
        </div>
      )}
      
      {/* All Candidates */}
      <div className="rounded-card shadow-barca-1 p-6 bg-white dark:bg-slate-800">
        <div className="flex items-center justify-between mb-4">
          <h3>Todos los Candidatos ({matches.length})</h3>
          
          <div className="flex items-center gap-3">
            <div className="relative">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400" />
              <input
                type="text"
                placeholder="Buscar por nombre o ubicación..."
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="pl-10 pr-4 py-2 rounded-input border border-gray-300 dark:border-gray-600 bg-white dark:bg-slate-700 text-sm w-64"
              />
            </div>
          </div>
        </div>
        
        <div className="space-y-2">
          {matches.map((match, index) => (
            <CandidateRow key={match.worker.id} match={match} rank={index + 1} />
          ))}
        </div>
      </div>
    </div>
  );
}

// ============================================================================
// COMPONENTES AUXILIARES
// ============================================================================

function MatchCard({ match, rank, isNotified, onNotify }: {
  match: MatchScore;
  rank: number;
  isNotified: boolean;
  onNotify: () => void;
}) {
  const { worker, totalScore, breakdown, alerts } = match;
  
  return (
    <motion.div
      initial={{ opacity: 0, y: 10 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ delay: rank * 0.1 }}
      className="rounded-card border-2 border-gray-200 dark:border-gray-700 p-4 bg-gradient-to-r from-white to-gray-50 dark:from-slate-800 dark:to-slate-800/50"
    >
      <div className="flex items-start gap-4">
        {/* Ranking Badge */}
        <div className={`w-10 h-10 rounded-full flex items-center justify-center shrink-0 ${
          rank === 1 ? 'bg-yellow-100 dark:bg-yellow-950/30 border-2 border-yellow-400' :
          rank === 2 ? 'bg-gray-200 dark:bg-gray-700 border-2 border-gray-400' :
          rank === 3 ? 'bg-orange-100 dark:bg-orange-950/30 border-2 border-orange-400' :
          'bg-blue-100 dark:bg-blue-950/30'
        }`}>
          <span className={rank <= 3 ? 'font-bold' : ''}>{rank}</span>
        </div>
        
        {/* Worker Info */}
        <div className="flex-1">
          <div className="flex items-start justify-between mb-3">
            <div className="flex items-center gap-3">
              <div className="w-12 h-12 rounded-full flex items-center justify-center text-white"
                   style={{ backgroundColor: 'var(--barca-blue)' }}>
                {worker.avatar}
              </div>
              <div>
                <div className="flex items-center gap-2 mb-1">
                  <h4>{worker.name}</h4>
                  {worker.preferredByClient && (
                    <Star className="w-4 h-4 fill-yellow-400 text-yellow-400" />
                  )}
                </div>
                <div className="flex items-center gap-3 text-sm text-gray-600 dark:text-gray-400">
                  <span className="capitalize">{worker.role}</span>
                  <span>•</span>
                  <div className="flex items-center gap-1">
                    <MapPin className="w-3.5 h-3.5" />
                    <span>{worker.location} ({worker.distanceToPlant}km)</span>
                  </div>
                  <span>•</span>
                  <div className="flex items-center gap-1">
                    <ThumbsUp className="w-3.5 h-3.5" />
                    <span>{worker.rating}/5</span>
                  </div>
                </div>
              </div>
            </div>
            
            {/* Score Badge */}
            <div className="text-center">
              <div className={`text-2xl mb-1 ${
                totalScore >= 85 ? 'text-green-600' :
                totalScore >= 70 ? 'text-blue-600' :
                totalScore >= 50 ? 'text-orange-600' :
                'text-gray-600'
              }`}>
                {totalScore}%
              </div>
              <p className="text-xs text-gray-500">Match</p>
            </div>
          </div>
          
          {/* Score Breakdown */}
          <div className="grid grid-cols-5 gap-2 mb-3">
            <ScoreBar label="Disponibilidad" score={breakdown.availability} max={25} />
            <ScoreBar label="Experiencia" score={breakdown.experience} max={25} />
            <ScoreBar label="Certificaciones" score={breakdown.certifications} max={20} />
            <ScoreBar label="Ubicación" score={breakdown.location} max={15} />
            <ScoreBar label="Cliente" score={breakdown.clientPreference} max={15} />
          </div>
          
          {/* Alerts */}
          {alerts.length > 0 && (
            <div className="flex items-start gap-2 p-2 rounded-input bg-yellow-50 dark:bg-yellow-950/20 border border-yellow-200 dark:border-yellow-800 mb-3">
              <AlertTriangle className="w-4 h-4 text-yellow-600 shrink-0 mt-0.5" />
              <div className="text-xs text-yellow-700 dark:text-yellow-400">
                {alerts.join(' • ')}
              </div>
            </div>
          )}
          
          {/* Additional Info */}
          <div className="flex items-center gap-4 text-xs text-gray-600 dark:text-gray-400 mb-3">
            <div className="flex items-center gap-1">
              <TrendingUp className="w-3.5 h-3.5" />
              <span>{worker.experienceWithClient} servicios con cliente</span>
            </div>
            <div className="flex items-center gap-1">
              <Clock className="w-3.5 h-3.5" />
              <span>{worker.hoursThisWeek}h esta semana</span>
            </div>
            <div className="flex items-center gap-1">
              <Award className="w-3.5 h-3.5" />
              <span>{worker.certifications.filter(c => c.status === 'valid').length} certificaciones vigentes</span>
            </div>
          </div>
          
          {/* Action Button */}
          <div className="flex items-center gap-2">
            <button
              onClick={onNotify}
              disabled={isNotified}
              className="px-4 py-2 rounded-button text-sm transition-all flex items-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed flex-1"
              style={{
                backgroundColor: isNotified ? 'var(--barca-gray-dark)' : 'var(--barca-blue)',
                color: 'white',
              }}
            >
              {isNotified ? (
                <>
                  <CheckCircle className="w-4 h-4" />
                  Notificación Enviada
                </>
              ) : (
                <>
                  <Send className="w-4 h-4" />
                  Enviar Notificación
                </>
              )}
            </button>
            
            <button className="px-4 py-2 rounded-button text-sm border border-gray-300 dark:border-gray-600 hover:bg-gray-50 dark:hover:bg-slate-700 transition-all flex items-center gap-2">
              <PhoneCall className="w-4 h-4" />
              Llamar
            </button>
          </div>
        </div>
      </div>
    </motion.div>
  );
}

function CandidateRow({ match, rank }: { match: MatchScore; rank: number }) {
  const { worker, totalScore, canAssign, blockingReasons } = match;
  
  return (
    <div className={`flex items-center gap-4 p-3 rounded-input border transition-all ${
      canAssign
        ? 'border-gray-200 dark:border-gray-700 hover:border-blue-400 dark:hover:border-blue-600 hover:bg-blue-50/50 dark:hover:bg-blue-950/10'
        : 'border-gray-200 dark:border-gray-700 opacity-60 bg-gray-50 dark:bg-slate-800/50'
    }`}>
      <span className="text-sm text-gray-500 w-8">{rank}</span>
      
      <div className="w-10 h-10 rounded-full flex items-center justify-center text-white shrink-0"
           style={{ backgroundColor: 'var(--barca-blue)' }}>
        {worker.avatar}
      </div>
      
      <div className="flex-1 min-w-0">
        <div className="flex items-center gap-2 mb-0.5">
          <h4 className="text-sm truncate">{worker.name}</h4>
          {worker.preferredByClient && (
            <Star className="w-3.5 h-3.5 fill-yellow-400 text-yellow-400 shrink-0" />
          )}
        </div>
        <div className="flex items-center gap-2 text-xs text-gray-500">
          <span className="capitalize">{worker.role}</span>
          <span>•</span>
          <span>{worker.location}</span>
          {!canAssign && blockingReasons.length > 0 && (
            <>
              <span>•</span>
              <span className="text-red-600">{blockingReasons[0]}</span>
            </>
          )}
        </div>
      </div>
      
      <div className={`px-3 py-1 rounded-pill text-xs ${
        totalScore >= 85 ? 'bg-green-100 dark:bg-green-950/30 text-green-700 dark:text-green-300' :
        totalScore >= 70 ? 'bg-blue-100 dark:bg-blue-950/30 text-blue-700 dark:text-blue-300' :
        totalScore >= 50 ? 'bg-orange-100 dark:bg-orange-950/30 text-orange-700 dark:text-orange-300' :
        'bg-gray-100 dark:bg-gray-800 text-gray-700 dark:text-gray-300'
      }`}>
        {totalScore}% match
      </div>
      
      {!canAssign && (
        <XCircle className="w-5 h-5 text-red-500 shrink-0" />
      )}
    </div>
  );
}

function ScoreBar({ label, score, max }: { label: string; score: number; max: number }) {
  const percentage = (score / max) * 100;
  
  return (
    <div>
      <div className="flex items-center justify-between mb-1">
        <span className="text-xs text-gray-600 dark:text-gray-400">{label}</span>
        <span className="text-xs">{Math.round(score)}/{max}</span>
      </div>
      <div className="h-1.5 bg-gray-200 dark:bg-gray-700 rounded-full overflow-hidden">
        <div
          className={`h-full transition-all rounded-full ${
            percentage >= 80 ? 'bg-green-500' :
            percentage >= 60 ? 'bg-blue-500' :
            percentage >= 40 ? 'bg-orange-500' :
            'bg-gray-400'
          }`}
          style={{ width: `${percentage}%` }}
        />
      </div>
    </div>
  );
}
