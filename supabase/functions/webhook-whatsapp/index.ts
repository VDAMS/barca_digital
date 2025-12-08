import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

serve(async (req) => {
    try {
        // 1. Parse incoming Twilio request (Form Data)
        const formData = await req.formData()
        const from = formData.get('From') as string // e.g., "whatsapp:+569..."
        const body = formData.get('Body') as string // e.g., "ACEPTO"

        console.log(`📩 Webhook received from: ${from}, body: ${body}`)

        // Clean phone number (remove "whatsapp:" prefix)
        const phoneNumber = from.replace('whatsapp:', '').trim()
        const responseText = body.trim().toUpperCase()

        // 2. Initialize Supabase Client
        const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
        const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
        const supabase = createClient(supabaseUrl, supabaseKey)

        // 3. Find Worker(s) by Phone Number
        // Since multiple supervisors might share the same test number, we fetch ALL matches.
        const { data: workers, error: workerError } = await supabase
            .from('tb_trabajadores')
            .select('run_trabajador, nombres_trabajador')
            .eq('telefono', phoneNumber)

        if (workerError || !workers || workers.length === 0) {
            console.error('❌ Worker not found for phone:', phoneNumber, workerError)
            return new Response(
                `<?xml version="1.0" encoding="UTF-8"?>
        <Response>
            <Message>Lo siento, no reconocemos este número en nuestro sistema.</Message>
        </Response>`,
                { headers: { "content-type": "text/xml" } }
            )
        }

        console.log(`👷 Found ${workers.length} workers with this phone. Checking assignments...`)

        // 4. Find Latest Pending Assignment for ANY of these workers
        const workerIds = workers.map(w => w.run_trabajador);

        const { data: assignment, error: assignmentError } = await supabase
            .from('tb_cuadrilla_trabajador')
            .select('id_cuadrilla, fecha_asignacion, run_trabajador')
            .in('run_trabajador', workerIds)
            .order('fecha_asignacion', { ascending: false })
            .limit(1)
            .single()

        if (assignmentError || !assignment) {
            console.log('⚠️ No assignments found for any matching worker')
            return new Response(
                `<?xml version="1.0" encoding="UTF-8"?>
        <Response>
            <Message>Hola, no encontramos asignaciones pendientes para tu número.</Message>
        </Response>`,
                { headers: { "content-type": "text/xml" } }
            )
        }

        // Identify which worker actually has the assignment
        const activeWorker = workers.find(w => w.run_trabajador === assignment.run_trabajador);
        const worker = activeWorker!; // Safe because assignment.run_trabajador must exist in workerIds

        console.log(`🎯 Active worker identified: ${worker.nombres_trabajador} for crew ${assignment.id_cuadrilla}`);

        // 5. Determine Action (Supervisor vs Individual)
        let replyMessage = ''
        let updateQuery = supabase.from('tb_cuadrilla_trabajador').update({})

        if (responseText.includes('CONFIRMAR EQUIPO')) {
            // --- SUPERVISOR ACTION: Confirm EVERYONE in the crew ---
            updateQuery = supabase
                .from('tb_cuadrilla_trabajador')
                .update({ estado: 'CONFIRMADO' })
                .eq('id_cuadrilla', assignment.id_cuadrilla)

            replyMessage = `✅ ¡Excelente! Has confirmado a todo el equipo de la cuadrilla #${assignment.id_cuadrilla}.`

        } else if (responseText.includes('REPORTAR BAJA')) {
            // --- SUPERVISOR ACTION: Report Issue ---
            updateQuery = supabase
                .from('tb_cuadrilla_trabajador')
                .update({ estado: 'CON_INCIDENCIA' })
                .eq('id_cuadrilla', assignment.id_cuadrilla)

            replyMessage = `⚠️ Entendido. Hemos marcado la cuadrilla #${assignment.id_cuadrilla} con incidencias para revisión.`

        } else if (responseText.includes('ACEPTO') || responseText.includes('SI')) {
            // --- INDIVIDUAL ACTION: Confirm Self ---
            updateQuery = supabase
                .from('tb_cuadrilla_trabajador')
                .update({ estado: 'CONFIRMADO' })
                .eq('id_cuadrilla', assignment.id_cuadrilla)
                .eq('run_trabajador', worker.run_trabajador)

            replyMessage = `✅ ¡Gracias ${worker.nombres_trabajador}! Has confirmado tu asistencia.`

        } else if (responseText.includes('RECHAZO') || responseText.includes('NO')) {
            // --- INDIVIDUAL ACTION: Reject Self ---
            updateQuery = supabase
                .from('tb_cuadrilla_trabajador')
                .update({ estado: 'RECHAZADO' })
                .eq('id_cuadrilla', assignment.id_cuadrilla)
                .eq('run_trabajador', worker.run_trabajador)

            replyMessage = `❌ Entendido ${worker.nombres_trabajador}. Hemos registrado tu rechazo.`

        } else {
            return new Response(
                `<?xml version="1.0" encoding="UTF-8"?>
        <Response>
            <Message>Por favor responde con una opción válida (ACEPTO, RECHAZO, CONFIRMAR EQUIPO, REPORTAR BAJA).</Message>
        </Response>`,
                { headers: { "content-type": "text/xml" } }
            )
        }

        // 6. Execute Update
        const { error: updateError } = await updateQuery

        if (updateError) {
            console.error('❌ Error updating status:', updateError)
            replyMessage = "Hubo un error técnico registrando tu respuesta."
        } else {
            console.log(`✅ Status updated successfully for crew ${assignment.id_cuadrilla}`)
        }

        // 7. Respond to Twilio (TwiML)
        return new Response(
            `<?xml version="1.0" encoding="UTF-8"?>
      <Response>
          <Message>${replyMessage}</Message>
      </Response>`,
            { headers: { "content-type": "text/xml" } }
        )

    } catch (error) {
        console.error(error)
        return new Response(JSON.stringify({ error: error.message }), {
            headers: { "Content-Type": "application/json" },
            status: 400,
        })
    }
})
