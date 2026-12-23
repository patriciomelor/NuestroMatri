"use client";

import Image from "next/image";
import Link from "next/link";
import { useEffect, useMemo, useState, type FormEvent } from "react";
import { EmptyState, Modal, Segmented } from "@/components/ui";
import { Icon } from "@/components/Icon";
import { createClient } from "@/lib/supabase/client";
import { notifyCollaborators } from "@/lib/push-notifications";
import { roleCanAccessPath } from "@/lib/roles";
import { useProfileRole } from "@/lib/useProfileRole";
import { rows, useLive } from "@/lib/useLive";
import type { Guest, GuestGroup, GuestSide, Profile, Rsvp } from "@/lib/types";

type GuestRow = Guest & { rsvps: Pick<Rsvp, "attending">[] | Pick<Rsvp, "attending"> | null };
const menu = [["/", "Resumen", "home"], ["/presupuesto", "Presupuesto", "wallet"], ["/tareas", "Tareas", "checkSquare"], ["/acuerdos", "Acuerdos", "handshake"], ["/invitados", "Invitados", "users"], ["/confirmaciones", "Confirmaciones", "mail"], ["/mesas", "Mesas", "table"], ["/regalos", "Regalos", "gift"], ["/cronograma", "Cronograma", "calendar"]] as const;
const sides: { value: GuestSide; label: string }[] = [{ value: "novio", label: "Pato" }, { value: "novia", label: "Andrea" }, { value: "comun", label: "Comunes" }];

export default function GuestsPage() {
  const supabase = createClient();
  const role = useProfileRole();
  const guestsQ = useLive<GuestRow[]>(() => rows<GuestRow>(supabase.from("guests").select("*, rsvps(attending)").order("first_name")), ["guests", "rsvps"], []);
  const groupsQ = useLive<GuestGroup[]>(() => rows<GuestGroup>(supabase.from("guest_groups").select("*").order("name")), ["guest_groups"], []);
  const profilesQ = useLive<Profile[]>(() => rows<Profile>(supabase.from("profiles").select("id,display_name,side,role")), ["profiles"], []);
  const [userId, setUserId] = useState("");
  const [groupModal, setGroupModal] = useState(false);
  const [editingGroup, setEditingGroup] = useState<GuestGroup | null>(null);
  const [selectedMemberIds, setSelectedMemberIds] = useState<string[]>([]);
  const [memberSearch, setMemberSearch] = useState("");
  const [guestModal, setGuestModal] = useState(false);
  const [editingGuest, setEditingGuest] = useState<Guest | null>(null);
  const [sideFilter, setSideFilter] = useState<"todos" | GuestSide>("todos");
  const [query, setQuery] = useState("");
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const me = profilesQ.data.find((profile) => profile.id === userId);

  useEffect(() => {
    void supabase.auth.getUser().then(({ data }) => setUserId(data.user?.id ?? ""));
  }, [supabase]);

  const visibleGuests = useMemo(() => guestsQ.data.filter((guest) => {
    const fullName = `${guest.first_name} ${guest.last_name}`.toLocaleLowerCase("es");
    return !guest.is_plus_one && (sideFilter === "todos" || guest.side === sideFilter) && fullName.includes(query.trim().toLocaleLowerCase("es"));
  }), [guestsQ.data, sideFilter, query]);
  const mainGuests = useMemo(() => guestsQ.data.filter((guest) => !guest.is_plus_one), [guestsQ.data]);
  const additionalGuests = guestsQ.data.filter((guest) => guest.is_plus_one);
  const confirmed = mainGuests.filter((guest) => responseOf(guest)?.attending).length;
  const confirmedAdditional = additionalGuests.filter((guest) => responseOf(guest)?.attending).length;
  const declined = guestsQ.data.filter((guest) => responseOf(guest) && !responseOf(guest)?.attending).length;
  const pending = guestsQ.data.filter((guest) => !responseOf(guest)).length;

  const memberOptions = useMemo(() => {
    const term = memberSearch.trim().toLocaleLowerCase("es");
    const bucket = (guest: Guest) => {
      if (editingGroup && guest.group_id === editingGroup.id) return 0;
      if (!guest.group_id) return 1;
      return 2;
    };
    return mainGuests
      .filter((guest) => `${guest.first_name} ${guest.last_name}`.toLocaleLowerCase("es").includes(term))
      .sort((a, b) => {
        const diff = bucket(a) - bucket(b);
        if (diff !== 0) return diff;
        return `${a.first_name} ${a.last_name}`.localeCompare(`${b.first_name} ${b.last_name}`, "es");
      });
  }, [mainGuests, memberSearch, editingGroup]);

  function openNewGroupModal() {
    setError("");
    setEditingGroup(null);
    setSelectedMemberIds([]);
    setMemberSearch("");
    setGroupModal(true);
  }

  function openEditGroupModal(group: GuestGroup) {
    setError("");
    setEditingGroup(group);
    setSelectedMemberIds(mainGuests.filter((guest) => guest.group_id === group.id).map((guest) => guest.id));
    setMemberSearch("");
    setGroupModal(true);
  }

  function closeGroupModal() {
    setGroupModal(false);
    setEditingGroup(null);
    setSelectedMemberIds([]);
    setMemberSearch("");
    setError("");
  }

  function toggleMember(guestId: string) {
    setSelectedMemberIds((prev) =>
      prev.includes(guestId) ? prev.filter((id) => id !== guestId) : [...prev, guestId]
    );
  }

  function openNewGuestModal() {
    setError("");
    setEditingGuest(null);
    setGuestModal(true);
  }

  function openEditGuestModal(guest: Guest) {
    setError("");
    setEditingGuest(guest);
    setGuestModal(true);
  }

  function closeGuestModal() {
    setGuestModal(false);
    setEditingGuest(null);
    setError("");
  }

  async function saveGroup(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSaving(true);
    setError("");
    const form = event.currentTarget;
    const data = new FormData(form);
    const name = String(data.get("name") ?? "").trim();
    const side = String(data.get("side") ?? me?.side ?? "comun") as GuestSide;
    const notes = String(data.get("notes") ?? "").trim() || null;

    if (!name) {
      setError("El nombre del grupo es obligatorio.");
      setSaving(false);
      return;
    }

    if (editingGroup) {
      const { error: updateError } = await supabase
        .from("guest_groups")
        .update({ name, side, notes })
        .eq("id", editingGroup.id);
      if (updateError) {
        setError(updateError.message);
        setSaving(false);
        return;
      }

      const originalIds = mainGuests.filter((guest) => guest.group_id === editingGroup.id).map((guest) => guest.id);
      const addedIds = selectedMemberIds.filter((id) => !originalIds.includes(id));
      const removedIds = originalIds.filter((id) => !selectedMemberIds.includes(id));

      if (addedIds.length) {
        const { error: addError } = await supabase.from("guests").update({ group_id: editingGroup.id }).in("id", addedIds);
        if (addError) {
          setError(addError.message);
          setSaving(false);
          return;
        }
        await supabase.from("guests").update({ group_id: editingGroup.id }).in("plus_one_of", addedIds);
      }

      if (removedIds.length) {
        const { error: removeError } = await supabase.from("guests").update({ group_id: null }).in("id", removedIds);
        if (removeError) {
          setError(removeError.message);
          setSaving(false);
          return;
        }
        await supabase.from("guests").update({ group_id: null }).in("plus_one_of", removedIds);
      }

      closeGroupModal();
      setNotice("Grupo familiar actualizado.");
      await Promise.all([groupsQ.reload(), guestsQ.reload()]);
      void notifyCollaborators("group_updated", name);
    } else {
      const { data: insertedGroup, error: insertError } = await supabase
        .from("guest_groups")
        .insert({ name, side, notes })
        .select("id")
        .single();
      if (insertError) {
        setError(insertError.message);
        setSaving(false);
        return;
      }

      if (selectedMemberIds.length && insertedGroup?.id) {
        const { error: assignError } = await supabase
          .from("guests")
          .update({ group_id: insertedGroup.id })
          .in("id", selectedMemberIds);
        if (assignError) {
          setError(assignError.message);
          setSaving(false);
          return;
        }
        await supabase.from("guests").update({ group_id: insertedGroup.id }).in("plus_one_of", selectedMemberIds);
      }

      form.reset();
      closeGroupModal();
      setNotice("Grupo familiar agregado.");
      await Promise.all([groupsQ.reload(), guestsQ.reload()]);
      void notifyCollaborators("group_added", name);
    }

    setSaving(false);
  }

  async function saveGuest(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSaving(true);
    setError("");
    const form = event.currentTarget;
    const data = new FormData(form);
    const firstName = String(data.get("first_name") ?? "").trim();
    const lastName = String(data.get("last_name") ?? "").trim();

    if (!firstName) {
      setError("El nombre del invitado es obligatorio.");
      setSaving(false);
      return;
    }

    const payload = {
      group_id: String(data.get("group_id") ?? "") || null,
      first_name: firstName,
      last_name: lastName,
      side: String(data.get("side") ?? me?.side ?? "comun") as GuestSide,
      guest_type: String(data.get("guest_type") ?? "adulto") as "adulto" | "nino",
      phone: String(data.get("phone") ?? "").trim() || null,
      email: String(data.get("email") ?? "").trim() || null,
      notes: String(data.get("notes") ?? "").trim() || null,
      plus_one_allowed: data.get("plus_one_allowed") === "on",
    };

    const fullName = `${firstName} ${lastName}`.trim();

    if (editingGuest) {
      const { error: updateError } = await supabase.from("guests").update(payload).eq("id", editingGuest.id);
      if (updateError) {
        setError(updateError.message);
        setSaving(false);
        return;
      }

      if (editingGuest.group_id !== payload.group_id || editingGuest.side !== payload.side) {
        await supabase
          .from("guests")
          .update({ group_id: payload.group_id, side: payload.side })
          .eq("plus_one_of", editingGuest.id);
      }

      closeGuestModal();
      setNotice("Invitado actualizado.");
      await guestsQ.reload();
      void notifyCollaborators("guest_updated", fullName);
    } else {
      const { error: insertError } = await supabase.from("guests").insert(payload);
      if (insertError) {
        setError(insertError.message);
        setSaving(false);
        return;
      }

      form.reset();
      closeGuestModal();
      setNotice("Invitado agregado.");
      await guestsQ.reload();
      void notifyCollaborators("guest_added", fullName);
    }

    setSaving(false);
  }

  async function copyInvite(group: GuestGroup) {
    const url = `${window.location.origin}/confirmar/${group.invite_code}`;
    try {
      await navigator.clipboard.writeText(url);
      setNotice(`Enlace de ${group.name} copiado.`);
    } catch {
      setError("No pudimos copiar el enlace. Puedes abrirlo desde la lista de grupos.");
    }
  }

  async function deleteGuest(guest: Guest) {
    if (!window.confirm(`¿Eliminar a ${guest.first_name} ${guest.last_name}?`)) return;
    const { error: deleteError } = await supabase.from("guests").delete().eq("id", guest.id);
    if (deleteError) setError(deleteError.message);
    else {
      await guestsQ.reload();
      void notifyCollaborators("guest_removed", `${guest.first_name} ${guest.last_name}`);
    }
  }

  const groupName = (id: string | null) => groupsQ.data.find((group) => group.id === id)?.name ?? "Sin grupo";

  return <div className="app-shell">
    <aside className="sidebar"><Link className="brand" href={role === "couple" ? "/" : role === "wedding_planner" ? "/invitados" : "/tareas"}><Image src="/icons/icon-192.png" alt="" width={44} height={44} priority /><span><span className="brand-title">NuestroMatri</span><span className="brand-sub">Pato &amp; Andrea</span></span></Link><div className="nav-section">Planificación</div>{menu.filter(([href]) => role ? roleCanAccessPath(role, href) : href === "/invitados").map(([href, label, icon]) => <Link className={`nav-link ${href === "/invitados" ? "active" : ""}`} href={href} key={href}><Icon name={icon} /><span>{label}</span></Link>)}{role === "couple" && <><div className="nav-section">Cuenta</div><Link className="nav-link" href="/ajustes"><Icon name="settings" /><span>Ajustes</span></Link></>}</aside>
    <main className="main"><div className="mobile-top"><Link className="brand" href="/"><Image src="/icons/icon-192.png" alt="" width={36} height={36} priority /><span className="brand-title">NuestroMatri</span></Link></div><div className="page">
      <header className="page-header"><div><div className="page-eyebrow">Lista y confirmaciones</div><h1 className="page-title">Invitados</h1><p className="page-subtitle">Organicen por familia, lado y respuesta.</p></div><div className="row wrap"><button className="btn btn-secondary" onClick={openNewGroupModal}><Icon name="users" />Nuevo grupo</button><button className="btn btn-primary" onClick={openNewGuestModal}><Icon name="userPlus" />Agregar invitado</button></div></header>
      {error && !groupModal && !guestModal && <p className="error-box" role="alert">{error}</p>}{notice && <p className="success-box" role="status">{notice}</p>}
      <section className="grid grid-4 mb-2"><article className="card stat"><div className="stat-label">Invitados</div><div className="stat-value">{mainGuests.length}</div><div className="stat-hint">Personas principales</div></article><article className="card stat"><div className="stat-label">Adicionales (+1)</div><div className="stat-value">{additionalGuests.length}</div><div className="stat-hint">Acompañantes registrados</div></article><article className="card stat"><div className="stat-label">Total invitados</div><div className="stat-value">{mainGuests.length + additionalGuests.length}</div><div className="stat-hint">Invitados y adicionales</div></article><article className="card stat"><div className="stat-label">Confirmados</div><div className="stat-value">{confirmed}</div><div className="stat-hint">Invitados principales</div></article><article className="card stat"><div className="stat-label">Adicionales confirmados</div><div className="stat-value">{confirmedAdditional}</div><div className="stat-hint">Acompañantes que asistirán</div></article><article className="card stat"><div className="stat-label">Total confirmados</div><div className="stat-value">{confirmed + confirmedAdditional}</div><div className="stat-hint">Invitados y adicionales</div></article><article className="card stat"><div className="stat-label">No asistirán</div><div className="stat-value">{declined}</div><div className="stat-hint">Respuestas recibidas</div></article><article className="card stat"><div className="stat-label">Pendientes</div><div className="stat-value">{pending}</div><div className="stat-hint">Aún sin responder</div></article></section>
      <section className="card mb-2"><div className="card-title"><h2>Grupos e invitaciones</h2><small>{groupsQ.data.length} grupos</small></div>{groupsQ.data.length ? <div className="list">{groupsQ.data.map((group) => <article className="list-item" key={group.id}><div className="stat-icon mauve"><Icon name="users" /></div><div className="grow"><strong>{group.name}</strong><div className="small muted">{sides.find((side) => side.value === group.side)?.label} · {guestsQ.data.filter((guest) => guest.group_id === group.id && !guest.is_plus_one).length} personas</div><Link className="code" href={`/confirmar/${group.invite_code}`} target="_blank">/confirmar/{group.invite_code}</Link>{group.notes && <div className="tiny muted">{group.notes}</div>}</div><div className="row wrap"><button className="btn btn-secondary btn-sm" onClick={() => void copyInvite(group)}><Icon name="copy" />Copiar enlace</button><button className="btn btn-ghost btn-icon" title={`Editar ${group.name}`} aria-label={`Editar ${group.name}`} onClick={() => openEditGroupModal(group)}><Icon name="edit" /></button></div></article>)}</div> : <EmptyState icon="users" title="Sin grupos familiares" text="Crea grupos para compartir un enlace de confirmación personalizado con cada invitación." action={<button className="btn btn-secondary" onClick={openNewGroupModal}><Icon name="plus" />Crear grupo</button>} />}</section>
      <section className="card"><div className="row-between wrap mb-2"><Segmented value={sideFilter} onChange={setSideFilter} options={[{ value: "todos", label: "Todos", count: visibleCount(guestsQ.data) }, ...sides.map((side) => ({ ...side, count: guestsQ.data.filter((guest) => !guest.is_plus_one && guest.side === side.value).length }))]} /><label className="field"><span className="label">Buscar invitado</span><input className="input" value={query} onChange={(event) => setQuery(event.target.value)} placeholder="Nombre o apellido" /></label></div>
        {visibleGuests.length ? <div style={{ overflowX: "auto" }}><table className="table"><thead><tr><th>Invitado</th><th>Grupo</th><th>Lado</th><th>Tipo</th><th>RSVP</th><th>+1</th><th aria-label="Acciones" /></tr></thead><tbody>{visibleGuests.map((guest) => { const response = responseOf(guest); return <tr key={guest.id}><td><strong>{guest.first_name} {guest.last_name}</strong><div className="tiny muted">{guest.phone ?? guest.email ?? ""}</div></td><td>{groupName(guest.group_id)}</td><td>{sides.find((side) => side.value === guest.side)?.label}</td><td>{guest.guest_type === "nino" ? "Niño/a" : "Adulto"}</td><td><span className={`badge ${response ? response.attending ? "sage" : "muted" : "mauve"}`}>{response ? response.attending ? "Confirmado" : "No asiste" : "Pendiente"}</span></td><td>{guest.plus_one_allowed ? "Permitido" : "—"}</td><td><div className="row" style={{ justifyContent: "flex-end" }}><button className="btn btn-ghost btn-icon" title="Editar invitado" aria-label={`Editar ${guest.first_name} ${guest.last_name}`} onClick={() => openEditGuestModal(guest)}><Icon name="edit" /></button><button className="btn btn-ghost btn-icon danger-text" title="Eliminar invitado" aria-label={`Eliminar ${guest.first_name} ${guest.last_name}`} onClick={() => void deleteGuest(guest)}><Icon name="trash" /></button></div></td></tr>; })}</tbody></table></div> : <EmptyState icon="users" title="No hay invitados en esta vista" text="Agrega personas individualmente o revisa el filtro seleccionado." action={<button className="btn btn-primary" onClick={openNewGuestModal}><Icon name="userPlus" />Agregar invitado</button>} />}
      </section>
    </div></main>
    <Modal open={groupModal} onClose={closeGroupModal} title={editingGroup ? "Editar grupo familiar" : "Nuevo grupo familiar"} footer={<><button className="btn btn-secondary" onClick={closeGroupModal}>Cancelar</button><button className="btn btn-primary" type="submit" form="group-form" disabled={saving}><Icon name="check" />{saving ? "Guardando…" : editingGroup ? "Guardar cambios" : "Crear grupo"}</button></>}>
      {error && <p className="error-box mb-2" role="alert">{error}</p>}
      <form key={editingGroup?.id ?? "new-group"} id="group-form" className="form-grid" onSubmit={saveGroup}>
        <label className="field full"><span className="label">Nombre del grupo</span><input className="input" name="name" required maxLength={120} placeholder="Familia Pérez" defaultValue={editingGroup?.name ?? ""} /></label>
        <label className="field full"><span className="label">Lado</span><select className="select" name="side" defaultValue={editingGroup?.side ?? me?.side ?? "comun"}>{sides.map((side) => <option key={side.value} value={side.value}>{side.label}</option>)}</select></label>
        <label className="field full"><span className="label">Notas</span><textarea className="textarea" name="notes" maxLength={1000} placeholder="Observaciones del grupo (opcional)" defaultValue={editingGroup?.notes ?? ""} /></label>
        {mainGuests.length > 0 && <div className="field full">
          <div className="row-between wrap"><span className="label">Integrantes ({selectedMemberIds.length})</span><input className="input" style={{ maxWidth: 220, padding: "6px 10px", fontSize: "0.85rem" }} value={memberSearch} onChange={(event) => setMemberSearch(event.target.value)} placeholder="Buscar persona…" aria-label="Buscar persona para el grupo" /></div>
          <div className="stack" style={{ maxHeight: 220, overflowY: "auto", padding: "10px 12px", border: "1px solid var(--line)", borderRadius: 12, gap: 8 }}>
            {memberOptions.length ? memberOptions.map((guest) => {
              const checked = selectedMemberIds.includes(guest.id);
              const otherGroup = guest.group_id && guest.group_id !== editingGroup?.id ? groupName(guest.group_id) : null;
              return <label className="check" key={guest.id}><input type="checkbox" checked={checked} onChange={() => toggleMember(guest.id)} /><span>{guest.first_name} {guest.last_name}{otherGroup ? <span className="tiny muted"> · en {otherGroup}</span> : null}</span></label>;
            }) : <span className="tiny muted">No se encontraron personas con ese nombre.</span>}
          </div>
        </div>}
      </form>
    </Modal>
    <Modal open={guestModal} onClose={closeGuestModal} title={editingGuest ? "Editar invitado" : "Agregar invitado"} footer={<><button className="btn btn-secondary" onClick={closeGuestModal}>Cancelar</button><button className="btn btn-primary" type="submit" form="guest-form" disabled={saving}><Icon name="check" />{saving ? "Guardando…" : editingGuest ? "Guardar cambios" : "Guardar invitado"}</button></>}>
      {error && <p className="error-box mb-2" role="alert">{error}</p>}
      <form key={editingGuest?.id ?? "new-guest"} id="guest-form" className="form-grid" onSubmit={saveGuest}>
        <label className="field"><span className="label">Nombre</span><input className="input" name="first_name" required maxLength={120} defaultValue={editingGuest?.first_name ?? ""} /></label>
        <label className="field"><span className="label">Apellido</span><input className="input" name="last_name" maxLength={120} defaultValue={editingGuest?.last_name ?? ""} /></label>
        <label className="field"><span className="label">Grupo familiar</span><select className="select" name="group_id" defaultValue={editingGuest?.group_id ?? ""}><option value="">Sin grupo</option>{groupsQ.data.map((group) => <option key={group.id} value={group.id}>{group.name}</option>)}</select></label>
        <label className="field"><span className="label">Lado</span><select className="select" name="side" defaultValue={editingGuest?.side ?? me?.side ?? "comun"}>{sides.map((side) => <option key={side.value} value={side.value}>{side.label}</option>)}</select></label>
        <label className="field"><span className="label">Tipo</span><select className="select" name="guest_type" defaultValue={editingGuest?.guest_type ?? "adulto"}><option value="adulto">Adulto</option><option value="nino">Niño/a</option></select></label>
        <label className="field"><span className="label">Teléfono</span><input className="input" name="phone" type="tel" defaultValue={editingGuest?.phone ?? ""} /></label>
        <label className="field"><span className="label">Correo</span><input className="input" name="email" type="email" defaultValue={editingGuest?.email ?? ""} /></label>
        <label className="check full"><input name="plus_one_allowed" type="checkbox" defaultChecked={editingGuest?.plus_one_allowed ?? false} /><span>Permitir acompañante (+1) a esta persona</span></label>
        <label className="field full"><span className="label">Notas</span><textarea className="textarea" name="notes" maxLength={1000} defaultValue={editingGuest?.notes ?? ""} /></label>
      </form>
    </Modal>
  </div>;
}

function responseOf(guest: GuestRow): Pick<Rsvp, "attending"> | null {
  return Array.isArray(guest.rsvps) ? guest.rsvps[0] ?? null : guest.rsvps;
}

function visibleCount(guests: GuestRow[]) {
  return guests.filter((guest) => !guest.is_plus_one).length;
}