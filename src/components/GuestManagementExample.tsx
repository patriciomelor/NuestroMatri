/**
 * Ejemplo de componentes React para gestionar invitados y grupos
 * con el nuevo sistema
 */

'use client';

import { useCallback, useEffect, useState } from 'react';
import { createClient } from '@/lib/supabase/client';
import type { Guest, GuestGroup, GuestSide } from '@/lib/types';

interface GuestStatsSummary {
  total_guests: number;
  with_group: number;
  without_group: number;
  by_side?: {
    novio?: number;
    novia?: number;
    comun?: number;
  };
}

// =====================================================================
// Hook personalizado para gestionar invitados
// =====================================================================

export const useGuests = () => {
  const supabase = createClient();
  const [guests, setGuests] = useState<Guest[]>([]);
  const [groups, setGroups] = useState<GuestGroup[]>([]);
  const [loading, setLoading] = useState(true);
  const [stats, setStats] = useState<GuestStatsSummary | null>(null);

  const fetchGuests = useCallback(async () => {
    try {
      const { data, error } = await supabase
        .from('guests')
        .select('*')
        .eq('is_plus_one', false)
        .order('created_at', { ascending: false });

      if (error) throw error;
      setGuests((data as Guest[]) || []);
    } finally {
      setLoading(false);
    }
  }, [supabase]);

  const fetchGroups = useCallback(async () => {
    try {
      const { data, error } = await supabase
        .from('guest_groups')
        .select('*')
        .order('created_at', { ascending: false });

      if (error) throw error;
      setGroups((data as GuestGroup[]) || []);
    } catch (error) {
      console.error('Error fetching groups:', error);
    }
  }, [supabase]);

  const fetchStats = useCallback(async () => {
    try {
      const { data, error } = await supabase
        .rpc('get_guest_stats');

      if (error) throw error;
      setStats((data?.[0] as GuestStatsSummary) || null);
    } catch (error) {
      console.error('Error fetching stats:', error);
    }
  }, [supabase]);

  const registerGuest = async (
    firstName: string,
    lastName: string,
    side: GuestSide,
    guestType: 'adulto' | 'nino' = 'adulto'
  ) => {
    try {
      const { data, error } = await supabase
        .rpc('register_guest_no_group', {
          p_first_name: firstName,
          p_last_name: lastName,
          p_side: side,
          p_guest_type: guestType,
        });

      if (error) throw error;
      
      await fetchGuests();
      return data;
    } catch (error) {
      console.error('Error registering guest:', error);
      throw error;
    }
  };

  const createGroup = async (
    name: string,
    side: GuestSide = 'comun',
    guestIds?: string[]
  ) => {
    try {
      const { data, error } = await supabase
        .rpc('create_group_and_add_guests', {
          p_group_name: name,
          p_side: side,
          p_guest_ids: guestIds || null,
        });

      if (error) throw error;
      
      await fetchGroups();
      await fetchGuests();
      return data;
    } catch (error) {
      console.error('Error creating group:', error);
      throw error;
    }
  };

  const addGuestsToGroup = async (groupId: string, guestIds: string[]) => {
    try {
      const { error } = await supabase
        .rpc('add_guests_to_group', {
          p_group_id: groupId,
          p_guest_ids: guestIds,
        });

      if (error) throw error;
      
      await fetchGuests();
      return true;
    } catch (error) {
      console.error('Error adding guests to group:', error);
      throw error;
    }
  };

  const removeGuestsFromGroup = async (guestIds: string[]) => {
    try {
      const { error } = await supabase
        .rpc('remove_guests_from_group', {
          p_guest_ids: guestIds,
        });

      if (error) throw error;
      
      await fetchGuests();
      return true;
    } catch (error) {
      console.error('Error removing guests from group:', error);
      throw error;
    }
  };

  useEffect(() => {
    let active = true;
    void Promise.all([
      supabase
        .from('guests')
        .select('*')
        .eq('is_plus_one', false)
        .order('created_at', { ascending: false }),
      supabase
        .from('guest_groups')
        .select('*')
        .order('created_at', { ascending: false }),
      supabase.rpc('get_guest_stats'),
    ]).then(([guestsRes, groupsRes, statsRes]) => {
      if (!active) return;
      if (!guestsRes.error) setGuests((guestsRes.data as Guest[]) || []);
      if (!groupsRes.error) setGroups((groupsRes.data as GuestGroup[]) || []);
      if (!statsRes.error) setStats((statsRes.data?.[0] as GuestStatsSummary) || null);
      setLoading(false);
    });
    return () => {
      active = false;
    };
  }, [supabase]);

  return {
    guests,
    groups,
    stats,
    loading,
    registerGuest,
    createGroup,
    addGuestsToGroup,
    removeGuestsFromGroup,
    refresh: () => {
      setLoading(true);
      return Promise.all([fetchGuests(), fetchGroups(), fetchStats()]);
    },
  };
};

// =====================================================================
// Componente: Formulario para registrar un invitado sin grupo
// =====================================================================

export const RegisterGuestForm = ({ onSuccess }: { onSuccess?: () => void }) => {
  const { registerGuest } = useGuests();
  const [loading, setLoading] = useState(false);
  const [formData, setFormData] = useState({
    firstName: '',
    lastName: '',
    side: 'comun' as 'novio' | 'novia' | 'comun',
    guestType: 'adulto' as 'adulto' | 'nino',
  });

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);

    try {
      await registerGuest(
        formData.firstName,
        formData.lastName,
        formData.side,
        formData.guestType
      );
      
      setFormData({ firstName: '', lastName: '', side: 'comun', guestType: 'adulto' });
      onSuccess?.();
    } catch (error) {
      console.error('Error:', error);
      alert('Error al registrar el invitado');
    } finally {
      setLoading(false);
    }
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4 p-4 border rounded-lg">
      <h3 className="font-bold">Registrar Nuevo Invitado</h3>
      
      <div>
        <label className="block text-sm font-medium">Nombre</label>
        <input
          type="text"
          required
          value={formData.firstName}
          onChange={(e) => setFormData({ ...formData, firstName: e.target.value })}
          className="w-full px-3 py-2 border rounded"
        />
      </div>

      <div>
        <label className="block text-sm font-medium">Apellido</label>
        <input
          type="text"
          value={formData.lastName}
          onChange={(e) => setFormData({ ...formData, lastName: e.target.value })}
          className="w-full px-3 py-2 border rounded"
        />
      </div>

      <div className="grid grid-cols-2 gap-4">
        <div>
          <label className="block text-sm font-medium">Lado</label>
          <select
            value={formData.side}
            onChange={(e) => setFormData({ ...formData, side: e.target.value as GuestSide })}
            className="w-full px-3 py-2 border rounded"
          >
            <option value="comun">Común</option>
            <option value="novio">Novio</option>
            <option value="novia">Novia</option>
          </select>
        </div>

        <div>
          <label className="block text-sm font-medium">Tipo</label>
          <select
            value={formData.guestType}
            onChange={(e) => setFormData({ ...formData, guestType: e.target.value as 'adulto' | 'nino' })}
            className="w-full px-3 py-2 border rounded"
          >
            <option value="adulto">Adulto</option>
            <option value="nino">Niño</option>
          </select>
        </div>
      </div>

      <button
        type="submit"
        disabled={loading}
        className="w-full bg-blue-500 text-white py-2 rounded hover:bg-blue-600 disabled:opacity-50"
      >
        {loading ? 'Registrando...' : 'Registrar Invitado'}
      </button>
    </form>
  );
};

// =====================================================================
// Componente: Lista de invitados sin grupo
// =====================================================================

export const UngroupedGuestsList = (props: { onGroupsCreated?: () => void }) => {
  void props.onGroupsCreated;
  const { guests, loading } = useGuests();
  const ungrouped = guests.filter(g => !g.group_id);

  if (loading) return <div>Cargando...</div>;

  return (
    <div className="p-4 border rounded-lg">
      <h3 className="font-bold mb-4">
        Invitados sin Grupo ({ungrouped.length})
      </h3>

      {ungrouped.length === 0 ? (
        <p className="text-gray-500">Todos los invitados están agrupados.</p>
      ) : (
        <div className="space-y-2">
          {ungrouped.map((guest) => (
            <div
              key={guest.id}
              className="flex items-center justify-between p-3 bg-gray-50 rounded"
            >
              <div>
                <p className="font-medium">
                  {guest.first_name} {guest.last_name}
                </p>
                <p className="text-sm text-gray-500">
                  {guest.side} • {guest.guest_type}
                </p>
              </div>
              <span className="text-xs bg-yellow-200 text-yellow-800 px-2 py-1 rounded">
                Sin grupo
              </span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

// =====================================================================
// Componente: Estadísticas de invitados
// =====================================================================

export const GuestStats = () => {
  const { stats, loading } = useGuests();

  if (loading || !stats) return <div>Cargando estadísticas...</div>;

  return (
    <div className="grid grid-cols-2 gap-4 p-4">
      <div className="bg-blue-50 p-4 rounded-lg">
        <p className="text-sm text-gray-600">Total de Invitados</p>
        <p className="text-3xl font-bold text-blue-600">{stats.total_guests}</p>
      </div>

      <div className="bg-green-50 p-4 rounded-lg">
        <p className="text-sm text-gray-600">Con Grupo</p>
        <p className="text-3xl font-bold text-green-600">{stats.with_group}</p>
      </div>

      <div className="bg-orange-50 p-4 rounded-lg">
        <p className="text-sm text-gray-600">Sin Grupo</p>
        <p className="text-3xl font-bold text-orange-600">{stats.without_group}</p>
      </div>

      <div className="bg-purple-50 p-4 rounded-lg">
        <p className="text-sm text-gray-600">Por Lado</p>
        <p className="text-sm text-purple-600">
          👨 Novio: {stats.by_side?.novio || 0} | 
          👰 Novia: {stats.by_side?.novia || 0} | 
          👥 Común: {stats.by_side?.comun || 0}
        </p>
      </div>
    </div>
  );
};

// =====================================================================
// Componente: Panel principal de gestión
// =====================================================================

export const GuestManagementPanel = () => {
  const [activeTab, setActiveTab] = useState<'stats' | 'ungrouped' | 'register'>('stats');

  return (
    <div className="max-w-6xl mx-auto p-4 space-y-4">
      <h1 className="text-3xl font-bold">Gestión de Invitados y Grupos</h1>

      <div className="flex gap-2 mb-4">
        <button
          onClick={() => setActiveTab('stats')}
          className={`px-4 py-2 rounded ${
            activeTab === 'stats'
              ? 'bg-blue-500 text-white'
              : 'bg-gray-200 text-gray-700'
          }`}
        >
          📊 Estadísticas
        </button>
        <button
          onClick={() => setActiveTab('ungrouped')}
          className={`px-4 py-2 rounded ${
            activeTab === 'ungrouped'
              ? 'bg-blue-500 text-white'
              : 'bg-gray-200 text-gray-700'
          }`}
        >
          👥 Sin Grupo
        </button>
        <button
          onClick={() => setActiveTab('register')}
          className={`px-4 py-2 rounded ${
            activeTab === 'register'
              ? 'bg-blue-500 text-white'
              : 'bg-gray-200 text-gray-700'
          }`}
        >
          ➕ Registrar
        </button>
      </div>

      {activeTab === 'stats' && <GuestStats />}
      {activeTab === 'ungrouped' && <UngroupedGuestsList />}
      {activeTab === 'register' && <RegisterGuestForm />}
    </div>
  );
}

export default GuestManagementPanel;
